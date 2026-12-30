"""Finds every text a person can see and checks that it is translated into all ten languages. Runs anywhere.
`--list` prints the texts. The languages are switched off in version 1, see Later/README.md."""
import glob, json, re, sys

LANGUAGES = ["es-419", "es", "pt-BR", "ja", "de", "fr", "it", "ko", "zh-Hant", "ar"]
PLURALS = {"ar": {"zero", "one", "two", "few", "many", "other"}}  # texts with a number need every form
AFTER_NUMBER = r"(days (?:to|late|since))\|(two|few|many)"  # see `localized(_:after:)` in Shared/Model.swift
CATALOG = "Later/Localizable.xcstrings"  # outside the app until the languages go live
SPOKEN = "Later/AppShortcuts.xcstrings"  # what people say to Siri. Apple wants those in a file of their own
WHOLE = r"Setup\.max\w+|-?days|.*\.count"  # these stand for a number, everything else in \( ) for words

def literals(code):
    """Every "text" in Swift code, with \\( ) turned into the marks Apple uses, and the few characters before it."""
    def text(i):
        out = ""
        while code[i] != '"':
            if code.startswith("\\(", i):
                start, depth, i = i + 2, 1, i + 2
                while depth:
                    if code[i] == '"': i = text(i + 1)
                    else: depth += {"(": 1, ")": -1}.get(code[i], 0); i += 1
                out += "%lld" if re.fullmatch(WHOLE, code[start:i - 1]) else "%@"
            elif code[i] == "\\": out += {"n": "\n"}.get(code[i + 1], code[i + 1]); i += 2
            else: out += code[i]; i += 1
        found.append((out, code[max(0, begin.pop() - 40):i]))
        return i + 1
    found, begin, i = [], [], 0
    real = text
    def text(i): begin.append(i); return real(i)
    while i < len(code):
        if code.startswith("//", i): i = code.find("\n", i) if "\n" in code[i:] else len(code)
        elif code[i] == '"': i = text(i + 1)
        else: i += 1
    return found

# Names of pictures, files, settings and links. Nobody reads these.
HIDDEN = r"[a-z0-9.\-]+|[a-z]+[A-Z]\w*|Sora-\w+|SampleCar|GB|AU|CA|https?://.*|%@|%lld|%@:%@|%02d|H|US|DE|FR|IT|JP|KR|row-.*|carglance://.*|look-.*|[^A-Za-z]*|u\{F8FF\} Weather|bg-%@.*|.*\.(jpg|png|json)|group\..*"
WORDS = {"price", "them"} | {"day to", "days to", "day late", "days late", "day since", "days since", "a month", "a year", "mi", "km"}

def texts():
    found = {}
    for path in sorted(glob.glob("App/**/*.swift", recursive=True) + glob.glob("Widgets/*.swift") + glob.glob("Shared/*.swift")):
        if path == "App/Demo.swift": continue
        code = re.sub(r"#if DEBUG.*?#endif", "", open(path, encoding="utf-8").read(), flags=re.S)
        code = re.sub(r"\btrace\(.*", "", code)  # notes for the tests
        code = code.replace(r"\(.applicationName)", "${applicationName}")
        for words, _ in literals(code):
            if words in WORDS or not re.fullmatch(HIDDEN, words): found.setdefault(words, path)
    return found

if __name__ == "__main__":
    needed = texts()
    if "--list" in sys.argv: print(json.dumps(needed, ensure_ascii=False, indent=0)); sys.exit()
    catalog = {words: entry for path in (CATALOG, SPOKEN) for words, entry in json.load(open(path, encoding="utf-8"))["strings"].items()}
    marks = lambda words: sorted(re.sub(r"\d\$", "", mark) for mark in re.findall(r"%(?:\d\$)?(?:@|lld)", words))
    problems = [f"not translated: “{words}” ({path})" for words, path in needed.items() if words not in catalog]
    problems += [f"no longer used: “{words}”" for words in catalog if words not in needed and not re.fullmatch(AFTER_NUMBER, words)]
    for words, entry in catalog.items():
        for language in ["ar"] if re.fullmatch(AFTER_NUMBER, words) else LANGUAGES:
            text = entry.get("localizations", {}).get(language, {})
            if language in PLURALS and "%lld" in words:
                forms = {form: unit["stringUnit"]["value"] for form, unit in text.get("variations", {}).get("plural", {}).items()}
                if set(forms) != PLURALS[language]: problems.append(f"{language}: not every number form of “{words}”")
                # The words for 0, 1 and 2 may say the number themselves.
                problems += [f"{language}: “{words}” needs its number in “{form}”" for form in ("few", "many", "other") if "%lld" not in forms.get(form, "")]
                continue
            value = text.get("stringUnit", {}).get("value", "")
            if not value: problems.append(f"{language}: missing “{words}”")
            elif marks(value) != marks(words) or value.count("${applicationName}") != words.count("${applicationName}"): problems.append(f"{language}: other numbers or names in “{value}”")
            elif value.count("\n") != words.count("\n"): problems.append(f"{language}: other lines in “{value}”")
    # Colour and tyre: the App Store version speaks British and Canadian English too. Australia gets the British words.
    english = json.load(open("Shared/Localizable.xcstrings", encoding="utf-8"))["strings"]
    for words in needed:
        for language, swaps in (("en-GB", (("olor", "olour"), ("tire", "tyre"))), ("en-CA", (("olor", "olour"),))):
            right = words
            for ours, theirs in swaps: right = re.sub(rf"\b([Cc]|t){ours[1:] if ours == 'tire' else ours}", lambda m: m[0].replace(ours, theirs), right)
            shown = english.get(words, {}).get("localizations", {}).get(language, {}).get("stringUnit", {}).get("value", words)
            if shown != right: problems.append(f"{language}: “{shown}” should be “{right}”")
    problems += [f"no longer used in English: “{words}”" for words in english if words not in needed]
    for language in LANGUAGES:
        page = open(f"Later/store/{language}.md", encoding="utf-8").read()
        plans = re.search(r"\*\*Plans:\*\* (.*) · (.*)", page).groups()
        for field, longest in (("Name", 30), ("Subtitle", 30), ("Keywords", 100), ("Plan text", 45)):
            if len(re.search(rf"\*\*{field}:\*\* (.*)", page)[1]) > longest: problems.append(f"{language}: {field} is longer than {longest}")
        if max(map(len, plans)) > 30: problems.append(f"{language}: a plan name is longer than 30")
    print(*problems or [f"{len(needed)} texts in {len(LANGUAGES)} languages."], sep="\n")
    sys.exit(bool(problems))
