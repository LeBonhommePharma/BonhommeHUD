"""Line-level editor for the saved-variables files the game writes.

The game writes one entry per line, without indentation, so a table is the lines from `["key"] = {` to its `},`.
SV keeps the file as a list of lines and changes only the lines it is told to, so every other byte stays as it was.

Safety, because these are a player's settings:
  * the file is only replaced by save(), never edited in place: the new text goes to a temporary file beside the
    target and takes its place in one step, so an interruption leaves either the old file or the new one, whole;
  * before it is written the new text must parse as saved-variables data (svlib), with balanced braces and no
    duplicated key; a text that fails is not written;
  * save() refuses when the file on disk is no longer the one that was read (the game or another tool wrote it).
Nothing here makes a backup or checks whether the game runs: the caller does both (see install.py).
"""
import hashlib
import os
import re
import tempfile

import svlib

STR = re.compile(r'"(?:\\.|[^"\\])*"')


class EditError(SystemExit):
    """The file is not shaped as expected, or an edit would damage it. Nothing has been written.

    A SystemExit, as in the first version of this module: uncaught, it ends a command-line tool with its message and
    status 1 and no traceback; callers that want to go on catch EditError.
    """


def bare(line):
    """The line without its string contents and without a trailing comment: what is left is structure."""
    return STR.sub('""', line).split('--')[0]


def bare_count(text):
    x = STR.sub('""', text)
    return x.count('{') - x.count('}')


class SV:
    def __init__(self, path):
        self.path = path
        with open(path, 'rb') as f:
            data = f.read()
        self.loaded_from, self.loaded_sha = os.path.abspath(path), hashlib.sha256(data).hexdigest()
        raw = data.decode('utf8')
        self.eol = '\r\n' if '\r\n' in raw else '\n'
        if self.eol == '\r\n' and '\n' in raw.replace('\r\n', ''):
            raise EditError('mixed line endings in %s: refusing to edit it line by line' % os.path.basename(path))
        self.L = raw.split(self.eol)
        self.log = []

    def end(self, a):
        """Index of the line that closes the table opened on line a."""
        d = 0
        for j in range(a, len(self.L)):
            b = bare(self.L[j])
            d += b.count('{') - b.count('}')
            if d == 0:
                return j
        raise EditError('unbalanced table starting at line %d' % (a + 1))

    def child(self, a, key):
        """Index of the direct child `key` of the table opened on line a, or None."""
        b, d, i = self.end(a), 0, a + 1
        while i < b:
            t = self.L[i].strip()
            if d == 0 and (t == key + ' = {' or t.startswith(key + ' = ')):
                return i
            x = bare(self.L[i])
            d += x.count('{') - x.count('}')
            i += 1
        return None

    def root(self, name):
        for i, l in enumerate(self.L):
            if l.strip() == name + ' = {':
                return i
        raise EditError('no top-level table ' + name)

    def resolve(self, rootname, path, create=True):
        """Line index of the table at rootname/path. Missing tables are created when create is true, else None is returned."""
        a = self.root(rootname)
        for k in path:
            c = self.child(a, k)
            if c is None:
                if not create:
                    return None
                self.L[a + 1:a + 1] = [k + ' = {', '},']
                c = a + 1
            elif not self.L[c].strip().endswith('{'):
                raise EditError('not a table: ' + k)
            a = c
        return a

    def set(self, rootname, path, key, val):
        a = self.resolve(rootname, path)
        c = self.child(a, key)
        new = '%s = %s,' % (key, val)
        p = '/'.join(path) + '/' + key
        if c is None:
            self.L.insert(a + 1, new)
            self.log.append((p, '(unset)', val))
        else:
            if self.L[c].strip().endswith('{'):
                raise EditError('is a table: ' + p)
            old = self.L[c].strip()
            self.L[c] = new
            self.log.append((p, old, val))

    def settable(self, rootname, path, key, body):
        a = self.resolve(rootname, path)
        c = self.child(a, key)
        blk = [key + ' = {'] + body + ['},']
        p = '/'.join(path) + '/' + key
        if c is None:
            self.L[a + 1:a + 1] = blk
            self.log.append((p, '(unset)', '{..}'))
        else:
            e = self.end(c) if self.L[c].strip().endswith('{') else c
            self.L[c:e + 1] = blk
            self.log.append((p, '(replaced)', '{..}'))

    def delete(self, rootname, path, key):
        a = self.resolve(rootname, path, create=False)
        if a is None:
            return
        c = self.child(a, key)
        if c is None:
            return
        e = self.end(c) if self.L[c].strip().endswith('{') else c
        self.log.append(('/'.join(path) + '/' + key, self.L[c].strip(), '(removed)'))
        del self.L[c:e + 1]

    def text(self):
        return self.eol.join(self.L)

    def check(self):
        """Raise EditError unless the current lines are well-formed saved-variables data."""
        t = self.text()
        if bare_count(t) != 0:
            raise EditError('braces do not balance after the edit')
        try:
            svlib.loads(t)
        except ValueError as e:
            raise EditError('the edited text is not valid saved-variables data: %s' % e)

    def save(self):
        """Check the text, then put it in place of self.path in one step. Raises EditError and writes nothing on any doubt."""
        self.check()
        target = os.path.abspath(self.path)
        if target == self.loaded_from and os.path.exists(target):
            with open(target, 'rb') as f:
                if hashlib.sha256(f.read()).hexdigest() != self.loaded_sha:
                    raise EditError('%s changed on disk since it was read (is the game running?): not written' % os.path.basename(target))
        data = self.text().encode('utf8')
        folder = os.path.dirname(target) or '.'
        fd, tmp = tempfile.mkstemp(prefix=os.path.basename(target) + '.', suffix='.tmp', dir=folder)
        try:
            with os.fdopen(fd, 'wb') as f:
                f.write(data)
                f.flush()
                os.fsync(f.fileno())
            if os.path.exists(target):
                os.chmod(tmp, os.stat(target).st_mode & 0o777)
            os.replace(tmp, target)
        finally:
            if os.path.exists(tmp):
                os.remove(tmp)
        self.loaded_from, self.loaded_sha = target, hashlib.sha256(data).hexdigest()
