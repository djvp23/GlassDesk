#!/usr/bin/env python3
"""Check shareable source files; output locations, never matched contents."""
import argparse
import ipaddress
import json
import os
from pathlib import Path
import re
import socket
import subprocess
import sys

ROOT = Path(__file__).resolve().parent.parent
RULES = {
    'private key': re.compile(r'-----BEGIN (?:RSA |EC |OPENSSH |DSA )?PRIVATE KEY-----'),
    'GitHub token': re.compile(r'\b(?:gh[pousr]_[A-Za-z0-9_]{20,}|github_pat_[A-Za-z0-9_]{30,})\b'),
    'AWS access key': re.compile(r'\bAKIA[0-9A-Z]{16}\b'),
    'Slack token': re.compile(r'\bxox[baprs]-[A-Za-z0-9-]{20,}\b'),
    'Windows account SID': re.compile(r'\bS-1-5-21-(?:[0-9]+-){3}[0-9]+\b'),
    'Windows profile path': re.compile(r'(?i)\b[A-Z]:[\\/]+Users[\\/]+(?!(?:Public|Default|Default User)[\\/])[^\\/\s\"\'<>]+'),
    'Unix home path': re.compile(r'(?i)(?<![\w/])/(?:home|Users)/(?!<|\$|\{)[A-Za-z0-9_.-]+/'),
}
FORBIDDEN_SUFFIXES = {'.reg','.pfx','.p12','.pem','.key','.mobileprovision','.ipa','.dll','.pdb','.exe','.log','.dmp','.png','.jpg','.jpeg','.webp','.zip','.7z','.bak'}
ALLOWED = {
    '.gitignore', '.github/workflows/privacy.yml', 'README.md', 'SECURITY.md',
    'THIRD_PARTY.md', 'LICENSE', 'LICENSES/MIT.txt', 'docs/preset.md',
    'presets/appearance.json', 'scripts/check_privacy.py', 'scripts/copy-mod.ps1',
    'scripts/apply-preset.ps1', 'tests/test-preset.ps1', 'tests/test-privacy.py',
    'mods/mac-island-dock.wh.cpp', 'mods/windows-11-file-explorer-styler.wh.cpp',
    'mods/windows-animations.wh.cpp', 'mods/shell-flyout-positions.wh.cpp',
}
IP = re.compile(r'(?<![\w.])(?:[0-9]{1,3}\.){3}[0-9]{1,3}(?![\w.])')
SECRET_KEY = re.compile(r'(?i)(?:password|passwd|api.?key|access.?token|refresh.?token|secret|webhook.?token)')

def json_credentials(value):
    if isinstance(value, dict):
        for key, child in value.items():
            if SECRET_KEY.search(str(key)) and isinstance(child, str) and child.strip():
                return True
            if json_credentials(child):
                return True
    if isinstance(value, list):
        return any(json_credentials(child) for child in value)
    return False

def issues(text):
    found = {name for name, rule in RULES.items() if rule.search(text)}
    for match in IP.finditer(text):
        try:
            ip = ipaddress.ip_address(match.group())
            if ip in ipaddress.ip_network('10' + '.0.0.0/8') or ip in ipaddress.ip_network('172' + '.16.0.0/12') or ip in ipaddress.ip_network('192' + '.168.0.0/16'):
                found.add('private network address')
        except ValueError:
            pass
    return found

def files():
    try:
        result = subprocess.run(['git','ls-files','-z','--cached','--others','--exclude-standard'], cwd=ROOT, stdout=subprocess.PIPE, stderr=subprocess.DEVNULL)
        if result.returncode == 0:
            return [ROOT / os.fsdecode(p) for p in result.stdout.split(b'\0') if p]
    except OSError:
        pass
    return [p for p in ROOT.rglob('*') if p.is_file() and '.git' not in p.parts and '__pycache__' not in p.parts]

def staged():
    try:
        result = subprocess.run(['git','diff','--cached','--diff-filter=ACMR','--name-only','-z'], cwd=ROOT, stdout=subprocess.PIPE, stderr=subprocess.DEVNULL)
        return [os.fsdecode(p) for p in result.stdout.split(b'\0') if p] if result.returncode == 0 else []
    except OSError:
        return []

def self_test():
    slash = chr(92)
    tests = {
        'Windows profile path': 'C:' + slash + 'Users' + slash + 'sampleperson' + slash + 'file',
        'Windows account SID': 'S-1-5-21-' + '100-200-300-400',
        'private key': '-----BEGIN ' + 'PRIVATE KEY-----',
        'GitHub token': 'ghp' + '_' + 'A' * 36,
        'AWS access key': 'AKIA' + '1' * 16,
        'Slack token': 'xoxb' + '-' + 'a' * 24,
        'private network address': '192' + '.168.12.34',
        'Unix home path': '/home/' + 'sampleperson' + '/file',
    }
    for expected, sample in tests.items():
        assert expected in issues(sample), expected
    assert not issues('C:' + slash + 'Users' + slash + 'Public' + slash + 'file')
    assert not issues('127.0.0.1 and 203.0.113.1')
    assert json_credentials({'api' + 'Key': 'example-secret-value'})
    assert not json_credentials({'api' + 'Key': ''})
    print('Privacy rule self-test passed.')

def main():
    parser=argparse.ArgumentParser()
    parser.add_argument('--self-test',action='store_true')
    parser.add_argument('--local-identifiers',action='store_true',help='Also check this computer’s hostname and private IP addresses without printing them.')
    args=parser.parse_args()
    if args.self_test:
        self_test()
        return 0
    local=[]
    if args.local_identifiers:
        local=[v for v in [socket.gethostname(),os.environ.get('USERNAME','')] if len(v)>=6]
        try:
            local += [v for v in socket.gethostbyname_ex(socket.gethostname())[2] if not v.startswith(('127.','169.254.'))]
        except OSError:
            pass
    problems=0
    checked=0
    def inspect(rel, raw, source):
        nonlocal problems
        rel=Path(rel)
        if rel.as_posix() not in ALLOWED:
            print(f'{rel}: unexpected file ({source}); review and explicitly allow it before sharing')
            problems+=1
            return
        if rel.suffix.lower() in FORBIDDEN_SUFFIXES or rel.name in {'.env','config.json'} or rel.name.startswith('.env.') and rel.name not in {'.env.example','.env.sample'}:
            print(f'{rel}: forbidden private or generated file ({source})')
            problems+=1
            return
        try:
            text=raw.decode('utf-8-sig')
        except UnicodeError:
            print(f'{rel}: non-text file ({source})')
            problems+=1
            return
        for issue in sorted(issues(text)):
            print(f'{rel}: {issue} ({source})')
            problems+=1
        if rel.suffix.lower() == '.json':
            try:
                if json_credentials(json.loads(text)):
                    print(f'{rel}: populated credential-like JSON field ({source})')
                    problems+=1
            except json.JSONDecodeError:
                print(f'{rel}: invalid JSON ({source})')
                problems+=1
        if any(identifier in text for identifier in local):
            print(f'{rel}: a local computer identifier ({source})')
            problems+=1
    for path in files():
        if not path.is_file():
            continue
        checked+=1
        rel=path.relative_to(ROOT)
        try:
            raw=path.read_bytes()
        except OSError:
            print(f'{rel}: unreadable file')
            problems+=1
            continue
        inspect(rel,raw,'working tree')
    for rel in staged():
        result = subprocess.run(['git','show',':' + rel], cwd=ROOT, stdout=subprocess.PIPE, stderr=subprocess.DEVNULL)
        if result.returncode:
            print(f'{rel}: cannot read staged content')
            problems+=1
        else:
            inspect(rel,result.stdout,'staged')
    if problems:
        print(f'Privacy check failed: {problems} issue(s). Review before sharing.')
        return 1
    print(f'Privacy check passed: {checked} files. Pattern checks cannot prove absence of all secrets.')
    return 0

if __name__=='__main__':
    sys.exit(main())
