"""Two passes: assign word addresses, then encode checked operands."""
import re
import sys
from pathlib import Path

OPS = "HALT LDI LOAD STORE ADD SUB AND OR XOR NOT JUMP BEQ BLTU".split()
FORMS = ["", "ri", "rm", "rm", "rr", "rr", "rr", "rr", "rr", "r", "t", "rrt", "rrt"]

def assemble(source):
    labels, lines, words = {}, [], []
    for n, raw in enumerate(source.splitlines(), 1):
        line = re.split(r";|#|//", raw)[0].strip().upper()
        if ":" in line:
            key, line = map(str.strip, line.split(":", 1))
            if not re.fullmatch("[A-Z_][A-Z_0-9]*", key) or key in labels:
                raise ValueError(f"{n}: invalid or duplicate label {key}")
            labels[key] = len(lines)
        if line:
            if len(lines) >= 64:
                raise ValueError(f"{n}: ROM overflow")
            lines.append((n, line))
    for n, line in lines:
        try:
            if line == "NOP":
                line = "ADD R0, R0"
            parts = line.split(None, 1)
            op = OPS.index(parts[0])
            args = [s.strip() for s in parts[1].split(",")] if len(parts)>1 else []
            word = op << 12
            for j, (kind, arg) in enumerate(zip(FORMS[op], args, strict=True)):
                if kind in "rm":
                    if kind == "m":
                        if not re.fullmatch(r"\[R[0-7]\]", arg):
                            raise ValueError("expected [Rn]")
                        arg = arg[1:-1]
                    if not re.fullmatch("R[0-7]", arg):
                        raise ValueError("invalid register")
                    word |= int(arg[1]) << (9-3*j)
                else:
                    v = labels[arg] if kind=="t" and arg in labels else int(arg, 0)
                    if not 0 <= v < (64 if kind=="t" else 256):
                        raise ValueError("operand out of range")
                    word |= v
            words.append(word)
        except ValueError as e:
            raise ValueError(f"{n}: {line}: {e}") from e
    return words

if __name__ == "__main__":
    try:
        words = assemble(Path(sys.argv[1]).read_text())
        Path(sys.argv[2]).write_text("@00\n"+"".join(f"{w:04X}\n" for w in words+[0]*(64-len(words))))
    except ValueError as err:
        sys.exit(str(err))
