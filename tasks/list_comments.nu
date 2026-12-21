#!/usr/bin/env nu

def tracking-fields [lines: list<string>, item: record]: nothing -> record {
    if not $item.tracked {
        return {date: null, status: null}
    }
    let field_prefix = match $item.prefix {
        '#' => '^\s*#\s*'
        '--' => '^\s*--\s*'
        _ if ($item.prefix | str starts-with //) => '^\s*//+\s*'
        _ => '^\s*\*?\s*'
    }
    let date = ($lines | get --optional ($item.index + 1) | default ''
        | parse --regex ($field_prefix + 'Date: (?<date>[0-9]{4}-[0-9]{2}-[0-9]{2})\s*$')
        | get --optional 0.date)
    let status = ($lines | get --optional ($item.index + 2) | default ''
        | parse --regex ($field_prefix + 'Status:\s*(?<status>.*?)(?:\s*\*/)?\s*$')
        | get --optional 0.status)
    {date: $date, status: $status}
}

def source-lines [file: path]: nothing -> list<string> {
    try {
        open --raw $file | lines
    } catch {|failure|
        error make {
            msg: $"Could not scan ($file): ($failure.msg)"
            label: {
                text: "source file"
                span: (metadata $file).span
            }
        }
    }
}

def source-comments [file: path, ...selected: string]: nothing -> table {
    let lines = source-lines $file
    $lines | enumerate | each {|line|
        let header = ($line.item
            | parse --regex '^\s*(?<prefix>--|//+|/\*+|\*|#)\s*(?<marker>EXPLANATION: KNOWLEDGE|EXPLANATION|KNOWLEDGE|DECLARATION|#WORKAROUND|#EXCUSE):\s*(?<comment>.*?)(?:\s*\*/)?\s*$'
            | get --optional 0)
        if $header == null {
            return null
        }
        let category = match $header.marker {
            'EXPLANATION: KNOWLEDGE' => 'explanation+knowledge'
            'EXPLANATION' => 'explanation'
            'KNOWLEDGE' => 'knowledge'
            'DECLARATION' => 'declaration'
            '#WORKAROUND' => 'workaround'
            '#EXCUSE' => 'excuse'
            _ => { return null }
        }
        let tracked = $category in [workaround excuse]
        if not ($category | split row + | any {|label| $label in $selected }) {
            return null
        }

        let fields = tracking-fields $lines {index: $line.index, prefix: $header.prefix, tracked: $tracked}
        let date = $fields.date
        let status = $fields.status
        let order = if not $tracked { 0 } else if $date != null { 1 } else { 2 }
        {
            file: $file
            line: ($line.index + 1)
            category: $category
            date: $date
            status: $status
            comment: $header.comment
            order: $order
        }
    }
}

# List source comment labels and locations. Pass explanation, knowledge, declaration, workaround, or excuse to filter.
export def list-comments [...categories: string]: nothing -> table {
    let available = [explanation knowledge declaration workaround excuse]
    let selected = if ($categories | is-empty) { $available } else { $categories }
    let unknown = $selected | where $it not-in $available
    if ($unknown | is-not-empty) {
        error make {
            msg: $"Unknown comment category: ($unknown | str join ', '). Use ($available | str join ', ')."
            label: {
                text: "category arguments"
                span: (metadata $categories).span
            }
        }
    }

    git ls-files -z --cached --others --exclude-standard
    | split row (char nul)
    | where (($it == nurfile or $it =~ '\.(lua|cts|js|jsx|mjs|mts|nix|nu|py|rs|toml|ts|tsx)$')
        and ($it | path type) == file)
    | uniq
    | each {|file| source-comments $file ...$selected }
    | flatten
    | sort-by order date file line
    | reject --optional order
}

# Reject project-banned labels, including either part of a paired label.
export def check-comment-labels [...banned: string]: nothing -> nothing {
    if ($banned | is-empty) { return }
    let violations = (list-comments ...$banned | each {|note|
        $"($note.file):($note.line): banned comment label in ($note.category)"
    })
    if ($violations | is-not-empty) {
        error make {
            msg: ($violations | str join (char nl))
            label: {
                text: "Banned categories"
                span: (metadata $banned).span
            }
        }
    }
}

# List labeled source comments from the project root.
def main [
    ...categories: string # Filter by explanation, knowledge, declaration, workaround, or excuse.
]: nothing -> table {
    list-comments ...$categories
}
