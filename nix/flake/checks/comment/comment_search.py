import pathlib
import re
import sys

import tree_sitter
import tree_sitter_bash
import tree_sitter_nix
import tree_sitter_rust

grammars = {
    ".nix": tree_sitter_nix,
    ".rs": tree_sitter_rust,
    ".sh": tree_sitter_bash,
}
comment_types = {"comment", "line_comment", "block_comment"}
script_comment = re.compile(r"[ \t]*#")


def create_parser(grammar):
    language = tree_sitter.Language(grammar.language())
    return tree_sitter.Parser(language)


parsers = {
    suffix: create_parser(grammar) for suffix, grammar in grammars.items()
}


def detect_shebang(node):
    return node.start_byte == 0 and node.text.startswith(b"#!")


def describe_node(node):
    text = node.text.decode()
    return text.split("\n")[0]


def list_script_comments(node):
    lines = node.text.decode().split("\n")
    first_row = node.start_point.row + 1
    return [
        (first_row + offset, line)
        for offset, line in enumerate(lines)
        if script_comment.match(line)
    ]


def list_comments(path):
    source = path.read_bytes()
    tree = parsers[path.suffix].parse(source)
    comments = []
    pending_nodes = [tree.root_node]
    while pending_nodes:
        node = pending_nodes.pop()
        pending_nodes.extend(node.children)
        if node.type in comment_types and not detect_shebang(node):
            row = node.start_point.row + 1
            comments.append((row, describe_node(node)))
        if node.type == "indented_string_expression":
            comments.extend(list_script_comments(node))
    return sorted(comments)


def report_comments(paths):
    comment_count = 0
    for path in paths:
        for row, text in list_comments(pathlib.Path(path)):
            print(f"error: comment: {path}:{row}: {text}")
            comment_count += 1
    return comment_count


if report_comments(sys.argv[1:]) > 0:
    sys.exit(1)
