import sys, re, os
# usage: rewrite.py <testfile> <ContractName> <creation hex file>
path, name, hexfile = sys.argv[1:4]
src = open(path, encoding='utf-8').read()
hexs = open(hexfile).read().strip()
if hexs.startswith('0x'): hexs = hexs[2:]

def strip_comments_mask(s):
    # returns mask of positions that are code (not comment/string)
    mask = [True]*len(s)
    i = 0
    while i < len(s):
        c = s[i]
        if s.startswith('//', i):
            j = s.find('\n', i)
            j = len(s) if j < 0 else j
            for k in range(i, j): mask[k] = False
            i = j
        elif s.startswith('/*', i):
            j = s.find('*/', i+2)
            j = len(s) if j < 0 else j+2
            for k in range(i, j): mask[k] = False
            i = j
        elif c in '"\'':
            j = i+1
            while j < len(s) and s[j] != c:
                if s[j] == '\\': j += 1
                j += 1
            for k in range(i, min(j+1, len(s))): mask[k] = False
            i = j+1
        else:
            i += 1
    return mask

def match_paren(s, i):
    depth = 0
    while i < len(s):
        if s[i] == '(':
            depth += 1
        elif s[i] == ')':
            depth -= 1
            if depth == 0:
                return i
        i += 1
    raise SystemExit('unbalanced')

mask = strip_comments_mask(src)
pat = re.compile(r'\bnew\s+' + re.escape(name) + r'\b')
out = []
pos = 0
count = 0
for m in pat.finditer(src):
    if not mask[m.start()]:
        continue
    i = m.end()
    value = '0'
    salt = None
    j = i
    while j < len(src) and src[j].isspace(): j += 1
    if j < len(src) and src[j] == '{':
        k = src.index('}', j)
        opts = src[j+1:k]
        for part in opts.split(','):
            part = part.strip()
            if not part: continue
            key, _, val = part.partition(':')
            key = key.strip(); val = val.strip()
            if key == 'value': value = val
            elif key == 'salt': salt = val
            else: raise SystemExit('unknown option ' + key)
        j = k+1
        while j < len(src) and src[j].isspace(): j += 1
    if j >= len(src) or src[j] != '(':
        raise SystemExit('new without args paren')
    end = match_paren(src, j)
    args = src[j+1:end].strip()
    if salt is None:
        call = 'BvVariantDeploy.create(%s, %s)' % (value, ('abi.encode(%s)' % args) if args else '""')
    else:
        call = 'BvVariantDeploy.create2(%s, %s, %s)' % (value, salt, ('abi.encode(%s)' % args) if args else '""')
    out.append(src[pos:m.start()])
    out.append('%s(%s)' % (name, call))
    pos = end+1
    count += 1
src2 = ''.join(out) + src[pos:]

# remaining references to type(Name).creationCode / runtimeCode cannot be redirected
if re.search(r'type\s*\(\s*' + re.escape(name) + r'\s*\)\s*\.\s*(creationCode|runtimeCode)', src2):
    raise SystemExit('unsupported type().creationCode')

lib = '''
// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

library BvVariantDeploy {
    function creation() internal pure returns (bytes memory) {
        return hex"%s";
    }
    function create(uint256 value, bytes memory args) internal returns (address addr) {
        bytes memory payload = bytes.concat(creation(), args);
        assembly {
            addr := create(value, add(payload, 0x20), mload(payload))
        }
        require(addr != address(0), "deploy failed");
    }
    function create2(uint256 value, bytes32 salt, bytes memory args) internal returns (address addr) {
        bytes memory payload = bytes.concat(creation(), args);
        assembly {
            addr := create2(value, add(payload, 0x20), mload(payload), salt)
        }
        require(addr != address(0), "deploy failed");
    }
}
''' % hexs
open(path, 'w', encoding='utf-8').write(src2)
open(os.path.join(os.path.dirname(path), 'BvVariantDeploy.sol'), 'w').write(lib)
# add import after pragma
t = open(path, encoding='utf-8').read()
if 'BvVariantDeploy.sol' not in t:
    t = re.sub(r'(pragma solidity[^;]*;)', r'\1\n\nimport {BvVariantDeploy} from "./BvVariantDeploy.sol";', t, count=1)
open(path, 'w', encoding='utf-8').write(t)
if count == 0:
    raise SystemExit('no deployment of ' + name + ' found')
print('rewrote', count)
