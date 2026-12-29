"""Mutation matrix for the GymFlow storage-migration task.

Each mutant starts from the pristine initial workspace plus solution/reference.patch,
then breaks one part of the migration; the verifier cases must catch it.
"""
import json
import os
import shutil
import subprocess

PKG = r'C:\Users\w\clawhunt\products\flutter_migrate'
BASE = os.path.join(PKG, 'environment', 'app')
CASES = os.path.join(PKG, 'tests', 'cases')
PATCH = os.path.join(PKG, 'solution', 'reference.patch')
WORK = os.path.join(PKG, 'work', 'mutants')

ENV = dict(os.environ, PUB_HOSTED_URL='https://pub.dev',
           FLUTTER_STORAGE_BASE_URL='https://storage.googleapis.com')


def _onexc(func, path, exc):
    os.chmod(path, 0o666)
    try:
        func(path)
    except Exception:
        os.chmod(os.path.dirname(path), 0o777)
        func(path)


def prepare(name):
    d = os.path.join(WORK, name)
    if os.path.exists(d):
        shutil.rmtree(d, onexc=_onexc)
    shutil.copytree(BASE, d)
    for junk in ('.dart_tool', 'build'):
        j = os.path.join(d, junk)
        if os.path.exists(j):
            shutil.rmtree(j, onexc=_onexc)
    return d


def apply_patch(d):
    subprocess.run(['git', 'apply', '--whitespace=nowarn', PATCH], cwd=d, check=True)


def install_cases(d):
    os.makedirs(os.path.join(d, 'test', '_verify'), exist_ok=True)
    for f in os.listdir(CASES):
        if f.endswith('.dart'):
            shutil.copy(os.path.join(CASES, f), os.path.join(d, 'test', '_verify', f))


def edit(path, old, new):
    src = open(path, encoding='utf-8').read()
    assert old in src, (path, old[:60])
    open(path, 'w', encoding='utf-8', newline='\n').write(src.replace(old, new, 1))


def run(cmd, cwd):
    p = subprocess.run(cmd, cwd=cwd, capture_output=True, shell=True, env=ENV, timeout=600)
    out = p.stdout.decode('utf-8', 'replace') + p.stderr.decode('utf-8', 'replace')
    return p.returncode, out


def judge(d):
    rc1, o1 = run('flutter analyze --fatal-infos', d)
    rc2, o2 = run('flutter test --reporter expanded', d)
    fails = o2.count(' [E]')
    passed = (rc1 == 0 and rc2 == 0 and fails == 0)
    return passed, rc1, rc2, fails


MUTANTS = []


def mutant(name):
    def register(fn):
        MUTANTS.append((name, fn))
        return fn

    return register


CODEC = os.path.join('lib', 'src', 'data', 'check_in_codec.dart')
STORE = os.path.join('lib', 'src', 'data', 'check_in_store.dart')


@mutant('version check dropped')
def _(d):
    edit(os.path.join(d, CODEC),
         "    if (version != formatVersion) {\n      throw CheckInFormatException('unsupported version $version');\n    }\n",
         '')


@mutant('legacy line with the wrong field count is skipped instead of rejected')
def _(d):
    edit(os.path.join(d, CODEC),
         "      if (parts.length != 4) {\n        throw CheckInFormatException('legacy line ${index + 1} must have 4 fields, got ${parts.length}');\n      }\n      result.add(_record(",
         "      if (parts.length != 4) {\n        continue;\n      }\n      result.add(_record(")


@mutant('JSON is tried first, legacy text with a brace breaks')
def _(d):
    edit(os.path.join(d, CODEC),
         "    if (text.startsWith('{')) {\n      return _decodeVersion1(text);\n    }\n    return _decodeLegacy(text);",
         "    try {\n      return _decodeVersion1(text);\n    } on CheckInFormatException {\n      return _decodeLegacy(text);\n    }")


@mutant('load rewrites a legacy snapshot (reading is migrating)')
def _(d):
    edit(os.path.join(d, STORE),
         "    return CheckInCodec.decode(text);\n  }",
         "    final items = CheckInCodec.decode(text);\n    if (isLegacy) {\n      _store.write(key, CheckInCodec.encode(items));\n    }\n    return items;\n  }")


@mutant('migrate always returns true')
def _(d):
    edit(os.path.join(d, STORE),
         "  bool migrate() {\n    if (!isLegacy) {\n      return false;\n    }\n    final items = load();\n    _store.write(key, CheckInCodec.encode(items));\n    return true;",
         "  bool migrate() {\n    final items = load();\n    _store.write(key, CheckInCodec.encode(items));\n    return true;")


@mutant('duplicate ids accepted')
def _(d):
    edit(os.path.join(d, CODEC),
         "    if (!seen.add(id)) {\n      throw CheckInFormatException('item $index repeats the id \"$id\"');\n    }",
         "    seen.add(id);")


@mutant('impossible date accepted (DateTime rolls it over)')
def _(d):
    edit(os.path.join(d, CODEC),
         "    if (parsed.year != year || parsed.month != month || parsed.day != day) {\n      throw CheckInFormatException('item $index has an impossible date \"$text\"');\n    }\n",
         '')


@mutant('time of day kept in the encoded date')
def _(d):
    edit(os.path.join(d, CODEC),
         "      'date': _formatDay(item.date),",
         "      'date': item.date.toIso8601String(),")


@mutant('encode reverses the record order')
def _(d):
    edit(os.path.join(d, CODEC),
         "        for (final item in items)",
         "        for (final item in items.reversed)")


@mutant('corrupt legacy text is overwritten by migrate')
def _(d):
    edit(os.path.join(d, STORE),
         "    final items = load();\n    _store.write(key, CheckInCodec.encode(items));\n    return true;",
         "    try {\n      final items = load();\n      _store.write(key, CheckInCodec.encode(items));\n    } on CheckInFormatException {\n      _store.write(key, CheckInCodec.encode(const []));\n    }\n    return true;")


@mutant('legacy decode does not trim fields')
def _(d):
    edit(os.path.join(d, CODEC),
         "        id: parts[0].trim(),\n        className: parts[1].trim(),\n        date: parts[2].trim(),\n        tag: parts[3].trim(),",
         "        id: parts[0],\n        className: parts[1],\n        date: parts[2],\n        tag: parts[3],")


results = []

d = prepare('reference')
apply_patch(d)
install_cases(d)
p, a, t, f = judge(d)
results.append(('reference migration (expected PASS)', p, a, t, f))

d = prepare('no_change')
install_cases(d)
p, a, t, f = judge(d)
results.append(('initial workspace, migration not done (expected FAIL)', p, a, t, f))

for name, fn in MUTANTS:
    d = prepare('m' + str(len(results)))
    apply_patch(d)
    fn(d)
    install_cases(d)
    p, a, t, f = judge(d)
    results.append((name + ' (expected FAIL)', p, a, t, f))

print()
for name, p, a, t, f in results:
    print(f'{"PASS" if p else "FAIL"} analyze_rc={a} test_rc={t} fails={f} | {name}')
json.dump(results, open(os.path.join(WORK, 'mutation_results.json'), 'w'), indent=1)
