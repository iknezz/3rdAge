import math
import re
from pathlib import Path

TYPES = {"int", "float", "bool", "string", "vector", "void", "long"}
QUALIFIERS = {"const", "static", "extern", "mutable", "export"}
COMPARISONS = {"<", "<=", ">", ">="}
DEFAULT_MAX_STEPS = 20_000_000
TOKEN = re.compile(r"""
    (?P<ws>\s+)
  | (?P<line>//[^\n]*)
  | (?P<block>/\*.*?(?:\*/|\Z))
  | (?P<num>\d+\.\d*(?:[eE][-+]?\d+)?|\.\d+(?:[eE][-+]?\d+)?|\d+(?:[eE][-+]?\d+)?)
  | (?P<str>"[^"\n]*")
  | (?P<name>[A-Za-z_][A-Za-z0-9_]*)
  | (?P<op>==|!=|<=|>=|&&|\|\||\+\+|--|\+=|-=|\*=|/=|[-+*/%<>=!(){}\[\],;.:?])
""", re.S | re.X)
_MISSING = object()


class XsError(Exception):
    pass


class _Break(Exception):
    pass


class _Continue(Exception):
    pass


class _Return(Exception):
    def __init__(self, value):
        super().__init__()
        self.value = value


def tokenize(text, source):
    tokens = []
    position = 0
    line = 1
    while position < len(text):
        match = TOKEN.match(text, position)
        if match is None:
            raise XsError(f"{source}:{line}: unexpected character {text[position]!r}")
        kind = match.lastgroup
        value = match.group(kind)
        if kind == "num":
            tokens.append(("num", float(value) if any(c in value for c in ".eE") else int(value), line))
        elif kind == "str":
            tokens.append(("str", value[1:-1], line))
        elif kind == "name":
            tokens.append(("name", value, line))
        elif kind == "op":
            tokens.append(("op", value, line))
        line += value.count("\n")
        position = match.end()
    tokens.append(("eof", None, line))
    return tokens


def text_of(value):
    if isinstance(value, bool):
        return "true" if value else "false"
    if isinstance(value, float):
        return "%f" % value
    if isinstance(value, tuple):
        return "(%f, %f, %f)" % value
    return str(value)


def coerce(kind, value):
    if kind in ("int", "long"):
        if isinstance(value, float):
            return int(value) if math.isfinite(value) else 0
        if isinstance(value, bool):
            return int(value)
        if isinstance(value, int):
            return value
        if isinstance(value, str):
            try:
                return int(float(value))
            except ValueError:
                return 0
        return 0
    if kind == "float":
        if isinstance(value, (int, float)):
            return float(value)
        if isinstance(value, str):
            try:
                return float(value)
            except ValueError:
                return 0.0
        return 0.0
    if kind == "bool":
        if isinstance(value, str):
            return value != ""
        if isinstance(value, tuple):
            return any(value)
        return bool(value)
    if kind == "string":
        return value if isinstance(value, str) else text_of(value)
    if kind == "vector":
        if isinstance(value, tuple) and len(value) == 3:
            return value
        return (0.0, 0.0, 0.0)
    return value


def default_of(kind):
    return {"int": 0, "long": 0, "float": 0.0, "bool": False, "string": "", "vector": (0.0, 0.0, 0.0)}.get(kind)


def truthy(value):
    if isinstance(value, str):
        return value != ""
    if isinstance(value, tuple):
        return any(value)
    return bool(value)


def _divide(a, b):
    if isinstance(a, tuple):
        return tuple(x / b for x in a) if b else (0.0, 0.0, 0.0)
    if isinstance(a, int) and isinstance(b, int):
        if b == 0:
            return 0
        quotient = abs(a) // abs(b)
        return quotient if (a >= 0) == (b >= 0) else -quotient
    if b == 0:
        return 0.0
    return a / b


def _modulo(a, b):
    if isinstance(a, int) and isinstance(b, int):
        if b == 0:
            return 0
        remainder = abs(a) % abs(b)
        return remainder if a >= 0 else -remainder
    if b == 0:
        return 0.0
    return math.fmod(a, b)


def _add(a, b):
    if isinstance(a, str) or isinstance(b, str):
        return text_of(a) + text_of(b)
    if isinstance(a, tuple) and isinstance(b, tuple):
        return (a[0] + b[0], a[1] + b[1], a[2] + b[2])
    return a + b


def _subtract(a, b):
    if isinstance(a, tuple) and isinstance(b, tuple):
        return (a[0] - b[0], a[1] - b[1], a[2] - b[2])
    return a - b


def _multiply(a, b):
    if isinstance(a, tuple) and not isinstance(b, tuple):
        return (a[0] * b, a[1] * b, a[2] * b)
    if isinstance(b, tuple) and not isinstance(a, tuple):
        return (b[0] * a, b[1] * a, b[2] * a)
    return a * b


def _equal(a, b):
    if isinstance(a, str) != isinstance(b, str):
        return False
    return a == b


BINARY = {
    "+": _add, "-": _subtract, "*": _multiply, "/": _divide, "%": _modulo,
    "==": _equal, "!=": lambda a, b: not _equal(a, b),
    "<": lambda a, b: a < b, ">": lambda a, b: a > b, "<=": lambda a, b: a <= b, ">=": lambda a, b: a >= b,
}
COMPOUND = {"+=": "+", "-=": "-", "*=": "*", "/=": "/"}
PRECEDENCE = [("||",), ("&&",), ("==", "!="), ("<", ">", "<=", ">="), ("+", "-"), ("*", "/", "%")]


class Parser:
    def __init__(self, tokens, source):
        self.tokens = tokens
        self.position = 0
        self.source = source

    def peek(self, offset=0):
        return self.tokens[min(self.position + offset, len(self.tokens) - 1)]

    def next(self):
        token = self.tokens[self.position]
        if token[0] != "eof":
            self.position += 1
        return token

    def at(self, kind, value=None, offset=0):
        token = self.peek(offset)
        return token[0] == kind and (value is None or token[1] == value)

    def accept(self, kind, value=None):
        if self.at(kind, value):
            return self.next()
        return None

    def expect(self, kind, value=None):
        token = self.next()
        if token[0] != kind or (value is not None and token[1] != value):
            wanted = value if value is not None else kind
            raise XsError(f"{self.source}:{token[2]}: expected {wanted!r}, found {token[1]!r}")
        return token

    def error(self, message):
        raise XsError(f"{self.source}:{self.peek()[2]}: {message}")

    def program(self):
        includes, functions, globals_ = [], [], []
        while not self.at("eof"):
            if self.accept("op", ";") or self.accept("op", "}"):
                continue
            if self.at("name", "include"):
                self.next()
                includes.append(self.expect("str")[1])
                self.accept("op", ";")
                continue
            if self.at("name", "rule"):
                self.error("rules are not supported")
            while self.at("name") and self.peek()[1] in QUALIFIERS:
                self.next()
            kind = self.expect("name")
            if kind[1] not in TYPES:
                raise XsError(f"{self.source}:{kind[2]}: expected a type, found {kind[1]!r}")
            name = self.expect("name")
            if self.at("op", "("):
                functions.append(self.function(kind[1], name[1], name[2]))
            else:
                globals_.append(self.declaration_rest(kind[1], name))
        return includes, functions, globals_

    def function(self, kind, name, line):
        self.expect("op", "(")
        params = []
        if self.at("name", "void") and self.at("op", ")", 1):
            self.next()
        while not self.at("op", ")"):
            while self.at("name") and self.peek()[1] in QUALIFIERS:
                self.next()
            param_kind = self.expect("name")[1]
            param_name = self.expect("name")[1]
            default = None
            if self.accept("op", "="):
                default = self.expression()
            params.append((param_kind, param_name, default))
            if not self.accept("op", ","):
                break
        self.expect("op", ")")
        body = self.block()
        return (name, kind, params, body, line)

    def declaration_rest(self, kind, name):
        value = None
        if self.accept("op", "="):
            value = self.expression()
        self.expect("op", ";")
        return ("decl", kind, name[1], value, name[2])

    def block(self):
        self.expect("op", "{")
        statements = []
        while not self.at("op", "}"):
            if self.at("eof"):
                self.error("missing '}'")
            statements.append(self.statement())
        self.expect("op", "}")
        return ("block", statements)

    def statement(self):
        token = self.peek()
        if token[0] == "op" and token[1] == "{":
            return self.block()
        if token[0] == "op" and token[1] == ";":
            self.next()
            return ("block", [])
        if token[0] == "name":
            word = token[1]
            if word in QUALIFIERS or (word in TYPES and self.at("name", None, 1)):
                while self.at("name") and self.peek()[1] in QUALIFIERS:
                    self.next()
                kind = self.expect("name")[1]
                name = self.expect("name")
                return self.declaration_rest(kind, name)
            if word == "if":
                self.next()
                self.expect("op", "(")
                condition = self.expression()
                self.expect("op", ")")
                then = self.statement()
                otherwise = None
                if self.accept("name", "else"):
                    otherwise = self.statement()
                return ("if", condition, then, otherwise)
            if word == "for":
                return self.for_statement()
            if word == "while":
                self.next()
                self.expect("op", "(")
                condition = self.expression()
                self.expect("op", ")")
                return ("while", condition, self.statement())
            if word == "do":
                self.next()
                body = self.statement()
                self.expect("name", "while")
                self.expect("op", "(")
                condition = self.expression()
                self.expect("op", ")")
                self.accept("op", ";")
                return ("do", body, condition)
            if word == "break":
                self.next()
                self.accept("op", ";")
                return ("break",)
            if word == "continue":
                self.next()
                self.accept("op", ";")
                return ("continue",)
            if word == "return":
                self.next()
                value = None
                if not self.at("op", ";") and not self.at("op", "}"):
                    value = self.expression()
                self.accept("op", ";")
                return ("return", value)
            if word in ("switch", "case", "goto", "label"):
                self.error(f"'{word}' is not supported")
        expression = self.expression()
        self.expect("op", ";")
        return ("expr", expression)

    def for_statement(self):
        self.next()
        self.expect("op", "(")
        if self.at("name") and self.at("op", "=", 1):
            name = self.next()[1]
            self.next()
            start = self.expression()
            self.expect("op", ";")
            if self.at("op") and self.peek()[1] in COMPARISONS:
                op = self.next()[1]
                bound = self.expression()
                self.expect("op", ")")
                return ("for", name, start, op, bound, self.statement())
            init = ("expr", ("assign", "=", name, start))
        else:
            init = ("block", []) if self.at("op", ";") else ("expr", self.expression())
            self.expect("op", ";")
        condition = None if self.at("op", ";") else self.expression()
        self.expect("op", ";")
        step = None if self.at("op", ")") else self.expression()
        self.expect("op", ")")
        return ("cfor", init, condition, step, self.statement())

    def expression(self):
        if self.at("name") and self.at("op", None, 1) and self.peek(1)[1] in ("=", "+=", "-=", "*=", "/="):
            name = self.next()[1]
            op = self.next()[1]
            return ("assign", op, name, self.expression())
        return self.binary(0)

    def binary(self, level):
        if level == len(PRECEDENCE):
            return self.unary()
        left = self.binary(level + 1)
        while self.at("op") and self.peek()[1] in PRECEDENCE[level]:
            op = self.next()[1]
            right = self.binary(level + 1)
            if op == "&&":
                left = ("and", left, right)
            elif op == "||":
                left = ("or", left, right)
            else:
                left = ("binary", op, left, right)
        return left

    def unary(self):
        if self.at("op", "-"):
            self.next()
            return ("negate", self.unary())
        if self.at("op", "+"):
            self.next()
            return self.unary()
        if self.at("op", "!"):
            self.next()
            return ("not", self.unary())
        if self.at("op", "++") or self.at("op", "--"):
            op = self.next()[1]
            name = self.expect("name")[1]
            return ("incdec", op, name, True)
        return self.postfix()

    def postfix(self):
        token = self.next()
        kind, value, line = token
        if kind == "num":
            return ("const", value)
        if kind == "str":
            return ("const", value)
        if kind == "op" and value == "(":
            inner = self.expression()
            self.expect("op", ")")
            return inner
        if kind == "name":
            if value == "true":
                return ("const", True)
            if value == "false":
                return ("const", False)
            if self.at("op", "("):
                self.next()
                args = []
                while not self.at("op", ")"):
                    args.append(self.expression())
                    if not self.accept("op", ","):
                        break
                self.expect("op", ")")
                return ("call", value, args, line)
            if self.at("op", "++") or self.at("op", "--"):
                op = self.next()[1]
                return ("incdec", op, value, False)
            return ("var", value, line)
        raise XsError(f"{self.source}:{line}: unexpected {value!r}")


class Frame:
    __slots__ = ("vars", "types")

    def __init__(self):
        self.vars = {}
        self.types = {}


class Function:
    __slots__ = ("name", "kind", "params", "body", "source")

    def __init__(self, name, kind, params, body, source):
        self.name = name
        self.kind = kind
        self.params = params
        self.body = body
        self.source = source


class Interpreter:
    def __init__(self, host, search_dirs, max_steps=DEFAULT_MAX_STEPS):
        self.host = host
        self.search_dirs = [Path(directory) for directory in search_dirs]
        self.max_steps = max_steps
        self.steps = 0
        self.functions = {}
        self.globals = Frame()
        self.global_decls = []
        self.loaded = set()
        self.files = []
        self.unknown_names = set()
        self.builtins = {
            "sqrt": lambda a: math.sqrt(max(0.0, float(a[0]))),
            "abs": lambda a: abs(a[0]),
            "sin": lambda a: math.sin(a[0]),
            "cos": lambda a: math.cos(a[0]),
            "tan": lambda a: math.tan(a[0]),
            "atan": lambda a: math.atan(a[0]),
            "atan2": lambda a: math.atan2(a[0], a[1]),
            "pow": lambda a: float(a[0]) ** float(a[1]),
            "min": lambda a: min(a[0], a[1]),
            "max": lambda a: max(a[0], a[1]),
            "floor": lambda a: float(math.floor(a[0])),
            "ceil": lambda a: float(math.ceil(a[0])),
            "vector": lambda a: (float(a[0]), float(a[1]), float(a[2])),
            "xsVectorSet": lambda a: (float(a[0]), float(a[1]), float(a[2])),
            "xsVectorGetX": lambda a: float(coerce("vector", a[0])[0]),
            "xsVectorGetY": lambda a: float(coerce("vector", a[0])[1]),
            "xsVectorGetZ": lambda a: float(coerce("vector", a[0])[2]),
            "xsVectorSetX": lambda a: (float(a[1]),) + coerce("vector", a[0])[1:],
            "xsVectorSetY": lambda a: (coerce("vector", a[0])[0], float(a[1]), coerce("vector", a[0])[2]),
            "xsVectorSetZ": lambda a: coerce("vector", a[0])[:2] + (float(a[1]),),
            "xsVectorLength": lambda a: math.sqrt(sum(c * c for c in coerce("vector", a[0]))),
            "xsVectorNormalize": lambda a: _normalize(coerce("vector", a[0])),
        }

    def find(self, name, relative_to=None):
        candidates = []
        if relative_to is not None:
            candidates.append(Path(relative_to).parent)
        candidates += self.search_dirs
        for directory in candidates:
            if not directory.is_dir():
                continue
            for child in directory.iterdir():
                if child.name.lower() == name.lower() and child.is_file():
                    return child
        return None

    def load(self, path):
        path = Path(path)
        key = path.name.lower()
        if key in self.loaded:
            return
        self.loaded.add(key)
        text = path.read_bytes().decode("latin-1")
        includes, functions, globals_ = Parser(tokenize(text, path.name), path.name).program()
        self.files.append(path)
        for include in includes:
            found = self.find(include, path)
            if found is None:
                raise XsError(f"{path.name}: include {include!r} not found")
            self.load(found)
        for name, kind, params, body, line in functions:
            self.functions[name] = Function(name, kind, [(p_kind, p_name, self.compile_expression(default) if default else None)
                                                         for p_kind, p_name, default in params],
                                            self.compile_statement(body), f"{path.name}:{line}")
        for decl in globals_:
            self.global_decls.append(self.compile_statement(decl))

    def run(self, entry="main"):
        for statement in self.global_decls:
            statement(self.globals)
        if entry not in self.functions:
            raise XsError(f"no function {entry!r}")
        return self.call_function(self.functions[entry], [])

    def tick(self):
        self.steps += 1
        if self.steps > self.max_steps:
            raise XsError(f"script ran more than {self.max_steps} steps")

    def call_function(self, function, args):
        frame = Frame()
        for index, (kind, name, default) in enumerate(function.params):
            if index < len(args):
                value = args[index]
            elif default is not None:
                value = default(frame)
            else:
                value = default_of(kind)
            frame.types[name] = kind
            frame.vars[name] = coerce(kind, value)
        try:
            function.body(frame)
        except _Return as result:
            return None if function.kind == "void" else coerce(function.kind, result.value)
        return None if function.kind == "void" else default_of(function.kind)

    def lookup(self, frame, name, line):
        value = frame.vars.get(name, _MISSING)
        if value is not _MISSING:
            return value
        value = self.globals.vars.get(name, _MISSING)
        if value is not _MISSING:
            return value
        try:
            return self.host.constant(name)
        except KeyError:
            if name not in self.unknown_names:
                self.unknown_names.add(name)
                self.host.warn(f"unknown name {name!r} (line {line}), using 0")
            return 0

    def assign(self, frame, name, value):
        if name in frame.vars:
            target = frame
        elif name in self.globals.vars:
            target = self.globals
        else:
            target = frame
        kind = target.types.get(name)
        target.vars[name] = coerce(kind, value) if kind else value
        return target.vars[name]

    def call(self, name, args):
        function = self.functions.get(name)
        if function is not None:
            return self.call_function(function, args)
        builtin = self.builtins.get(name)
        if builtin is not None:
            try:
                return builtin(args)
            except (IndexError, TypeError, ValueError, OverflowError) as error:
                self.host.warn(f"{name}{tuple(args)} failed: {error}")
                return 0
        return self.host.call(name, args)

    def compile_expression(self, node):
        kind = node[0]
        if kind == "const":
            value = node[1]
            return lambda frame: value
        if kind == "var":
            name, line = node[1], node[2]
            lookup = self.lookup
            return lambda frame: lookup(frame, name, line)
        if kind == "call":
            name = node[1]
            args = [self.compile_expression(arg) for arg in node[2]]
            call = self.call
            return lambda frame: call(name, [arg(frame) for arg in args])
        if kind == "binary":
            op = BINARY[node[1]]
            left = self.compile_expression(node[2])
            right = self.compile_expression(node[3])
            symbol = node[1]

            def binary(frame):
                a = left(frame)
                b = right(frame)
                try:
                    return op(a, b)
                except TypeError:
                    raise XsError(f"cannot apply {symbol!r} to {text_of(a)!r} and {text_of(b)!r}") from None
            return binary
        if kind == "and":
            left = self.compile_expression(node[1])
            right = self.compile_expression(node[2])
            return lambda frame: truthy(left(frame)) and truthy(right(frame))
        if kind == "or":
            left = self.compile_expression(node[1])
            right = self.compile_expression(node[2])
            return lambda frame: truthy(left(frame)) or truthy(right(frame))
        if kind == "negate":
            inner = self.compile_expression(node[1])
            return lambda frame: _multiply(inner(frame), -1)
        if kind == "not":
            inner = self.compile_expression(node[1])
            return lambda frame: not truthy(inner(frame))
        if kind == "assign":
            op, name = node[1], node[2]
            value = self.compile_expression(node[3])
            assign = self.assign
            if op == "=":
                return lambda frame: assign(frame, name, value(frame))
            combine = BINARY[COMPOUND[op]]
            lookup = self.lookup
            return lambda frame: assign(frame, name, combine(lookup(frame, name, 0), value(frame)))
        if kind == "incdec":
            op, name, prefix = node[1], node[2], node[3]
            delta = 1 if op == "++" else -1
            lookup = self.lookup
            assign = self.assign

            def incdec(frame):
                before = lookup(frame, name, 0)
                after = assign(frame, name, before + delta)
                return after if prefix else before
            return incdec
        raise XsError(f"unknown expression {kind}")

    def compile_statement(self, node):
        kind = node[0]
        tick = self.tick
        if kind == "block":
            statements = [self.compile_statement(child) for child in node[1]]

            def block(frame):
                for statement in statements:
                    statement(frame)
            return block
        if kind == "decl":
            var_kind, name = node[1], node[2]
            value = self.compile_expression(node[3]) if node[3] is not None else None

            def declare(frame):
                tick()
                frame.types[name] = var_kind
                frame.vars[name] = coerce(var_kind, value(frame)) if value else default_of(var_kind)
            return declare
        if kind == "expr":
            expression = self.compile_expression(node[1])

            def evaluate(frame):
                tick()
                expression(frame)
            return evaluate
        if kind == "if":
            condition = self.compile_expression(node[1])
            then = self.compile_statement(node[2])
            otherwise = self.compile_statement(node[3]) if node[3] is not None else None

            def if_(frame):
                tick()
                if truthy(condition(frame)):
                    then(frame)
                elif otherwise is not None:
                    otherwise(frame)
            return if_
        if kind == "for":
            name, op = node[1], node[3]
            start = self.compile_expression(node[2])
            bound = self.compile_expression(node[4])
            body = self.compile_statement(node[5])
            compare = BINARY[op]
            step = 1 if op in ("<", "<=") else -1
            lookup = self.lookup
            assign = self.assign

            def for_(frame):
                if name not in frame.vars and name not in self.globals.vars:
                    frame.types[name] = "int"
                assign(frame, name, start(frame))
                while True:
                    tick()
                    if not compare(lookup(frame, name, 0), bound(frame)):
                        break
                    try:
                        body(frame)
                    except _Break:
                        break
                    except _Continue:
                        pass
                    assign(frame, name, lookup(frame, name, 0) + step)
            return for_
        if kind == "cfor":
            init = self.compile_statement(node[1])
            condition = self.compile_expression(node[2]) if node[2] is not None else (lambda frame: True)
            step = self.compile_expression(node[3]) if node[3] is not None else (lambda frame: None)
            body = self.compile_statement(node[4])

            def cfor(frame):
                init(frame)
                while True:
                    tick()
                    if not truthy(condition(frame)):
                        break
                    try:
                        body(frame)
                    except _Break:
                        break
                    except _Continue:
                        pass
                    step(frame)
            return cfor
        if kind == "while":
            condition = self.compile_expression(node[1])
            body = self.compile_statement(node[2])

            def while_(frame):
                while True:
                    tick()
                    if not truthy(condition(frame)):
                        break
                    try:
                        body(frame)
                    except _Break:
                        break
                    except _Continue:
                        pass
            return while_
        if kind == "do":
            body = self.compile_statement(node[1])
            condition = self.compile_expression(node[2])

            def do(frame):
                while True:
                    tick()
                    try:
                        body(frame)
                    except _Break:
                        break
                    except _Continue:
                        pass
                    if not truthy(condition(frame)):
                        break
            return do
        if kind == "break":
            def break_(frame):
                raise _Break()
            return break_
        if kind == "continue":
            def continue_(frame):
                raise _Continue()
            return continue_
        if kind == "return":
            value = self.compile_expression(node[1]) if node[1] is not None else (lambda frame: None)

            def return_(frame):
                raise _Return(value(frame))
            return return_
        raise XsError(f"unknown statement {kind}")


def _normalize(vector):
    length = math.sqrt(sum(c * c for c in vector))
    if length == 0:
        return (0.0, 0.0, 0.0)
    return tuple(c / length for c in vector)
