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
    let date = ($lines | skip ($item.index + 1) | first 1 | str join
        | parse --regex ($field_prefix + 'Date: (?<date>[0-9]{4}-[0-9]{2}-[0-9]{2})\s*$')
        | get --optional 0.date)
    let status = ($lines | skip ($item.index + 2) | first 1 | str join
        | parse --regex ($field_prefix + 'Status:\s*(?<status>.*?)(?:\s*\*/)?\s*$')
        | get --optional 0.status)
    {date: $date, status: $status}
}

def unlabeled-comments [file: path, ...lines: string]: nothing -> table {
    let ext = $file | path parse | get extension
    let nu_source = (
        $ext == nu or $file == nurfile or (($lines | first 1 | str join) =~ '^#!.*\bnu\b')
    )
    let slash = $ext in [
        ts
        tsx
        js
        jsx
        mts
        cts
        mjs
        rs
        prisma
        ron
    ]
    let marker = if $slash { '//+' } else if $ext == lua { '--' } else { '#' }
    let block = $slash or $ext in [css nix]
    let prefix = if $ext == css { '/\*+' } else if $block { $marker + '|/\*+' } else { $marker }
    let pattern = '^(?<code>(?:[^"\x27\x60\\]|\\.|"(?:[^"\\]|\\.)*"|\x27(?:[^\x27\\]|\\.)*\x27|\x60[^\x60]*\x60)*?)(?<prefix>' + $prefix + ')\s*(?<text>.*)$'
    let label = '^(?:EXPLANATION|DECLARATION|KNOWLEDGE|#WORKAROUND|#EXCUSE):'
    let directive = '^(?:(?:oxlint|eslint|tslint)(?:-(?:disable|enable|env)\b|\s+\w+:)|(?:biome|prettier|nu-lint)-ignore\b|no-bash-(?:script-)?allow:|(?:shellcheck|stylua|statix|deadnix|nixfmt|rustfmt)\b|@ts-|(?:pyright|basedpyright|pylint|ruff|type|fmt|pragma):|noqa\b|@(?:layer|module-group|zod)\b|-@|<reference\b)'
    mut rows = []
    mut previous = ''
    mut multiline = ''
    mut first = true
    mut signature = false
    for line in ($lines | enumerate) {
        let raw = $line.item
        let number = $line.index + 1
        if ($multiline | is-not-empty) {
            let parts = $raw | split row $multiline
            if ($parts | length) > 1 { $multiline = '' }
            let text = $parts | first | str replace --regex '^\s*\*?\s*' '' | str trim
            if ($text | is-empty) or not $first { continue }
            $first = false
            if $text !~ $label and $text !~ $directive {
                $rows ++= [
                    {line: $number, comment: $text}
                ]
            }
            continue
        }
        if $nu_source {
            if $raw =~ '^\s*(?:export\s+)?(?:def|extern)\s+.*\[' { $signature = true }
            if $signature {
                if $raw =~ '\]' { $signature = false }
                $previous = ''
                continue
            }
        }
        if $ext == py and $raw =~ '^\s*[\w.]+\s*=\s*[rRfFbBuU]{0,2}(?:"""|\x27{3})' {
            let end = if $raw =~ '\x22{3}' { '"""' } else { "'''" }
            if ($raw | split row $end | length) == 2 {
                $multiline = $end
                $first = false
            }
            $previous = ''
            continue
        }
        if $block and $raw =~ '^\s*/\*+/\s*$' { continue }
        let doc = $ext == py and $raw =~ '^\s*[rRuU]?(?:"""|\x27{3})'
        if not $doc and $raw !~ $prefix {
            $previous = ''
            continue
        }
        let match = if $doc {
            $raw | parse --regex '^(?<code>\s*)[rRuU]?(?<prefix>"""|\x27{3})(?<text>.*)$' | first
        } else {
            $raw | parse --regex $pattern | get --optional 0
        }
        if $match == null {
            $previous = ''
            continue
        }
        let standalone = $match.code | str trim | is-empty
        let needs_space = $nu_source or $ext in [yaml yml] or ($ext == nix and $match.prefix != '#')
        if $needs_space and not $standalone and $match.code !~ '[[:space:]]$' {
            $previous = ''
            continue
        }
        let is_block = $doc or ($match.prefix | str starts-with '/*')
        let key = $match.code + $match.prefix
        let continued = $standalone and $previous == $key
        $previous = if $standalone and not $is_block { $key } else { '' }
        let text = if $is_block {
            let end = if $doc { $match.prefix } else { '*/' }
            let parts = $match.text | split row $end
            if ($parts | length) == 1 { $multiline = $end }
            $parts | first | str trim
        } else {
            $match.text | str trim
        }
        $first = ($text | is-empty)
        if $first or $text =~ $directive or ($number == 1 and $raw =~ '^#!') {
            $previous = ''
            continue
        }
        if ($continued and $text !~ '^#\s') or $text =~ $label { continue }
        if $nu_source and $standalone {
            let next = (
                $lines
                | skip $number
                | skip while {|s| $s =~ '^\s*#' }
                | first 1
                | str join
            )
            if $next =~ '^\s*(?:export\s+(?:def|extern)\s|def\s+(?:--\S+\s+)*(?:main\b|[\x22\x27]main\b))' { continue }
        }
        $rows ++= [
            {line: $number, comment: $text}
        ]
    }
    $rows | each {|row|
        {
            file: $file
            line: $row.line
            category: unlabeled
            date: null
            status: null
            comment: $row.comment
            order: 0
        }
    }
}

def source-comments [file: path, ...selected: string]: nothing -> table {
    let lines = try {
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
    let unlabeled = if unlabeled in $selected { unlabeled-comments $file ...$lines } else { [] }
    if $selected == [unlabeled] { return $unlabeled }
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
    } | append $unlabeled
}

# List source comment labels and locations. Pass explanation, knowledge, declaration, workaround, excuse, or unlabeled to filter.
export def list-comments [...categories: string]: nothing -> table {
    let available = [explanation knowledge declaration workaround excuse]
    let selected = if ($categories | is-empty) { $available } else { $categories }
    let unknown = $selected | where $it not-in ($available | append unlabeled)
    if ($unknown | is-not-empty) {
        error make {
            msg: $"Unknown comment category: ($unknown | str join ', '). Use ($available | str join ', '), or unlabeled."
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

# List labeled comments by default or pass unlabeled for review.
def main [
    ...categories: string # Filter by explanation, knowledge, declaration, workaround, excuse, or unlabeled.
]: nothing -> table {
    list-comments ...$categories
}
