if !empty(&l:indentexpr) || !empty(&l:equalprg)
    finish
endif

function! s:GetPowerShellIndent() abort
    " C indentation treats leading # characters as preprocessor directives.
    if getline(v:lnum) !~# '^\s*#'
        return cindent(v:lnum)
    endif

    let previous = prevnonblank(v:lnum - 1)
    if previous == 0
        return 0
    endif

    let previous_line = getline(previous)
    let amount = indent(previous)

    if previous_line !~# '^\s*#' && previous_line =~# '{\s*$'
        let amount += shiftwidth()
    endif

    return amount
endfunction

" Smartindent prevents shifting lines starting with # even with `indentexpr`.
setlocal nosmartindent

" PowerShell statements do not require trailing semicolons.
" Disable C-style continuation indentation.
setlocal cinoptions+=+0
setlocal indentexpr=<SID>GetPowerShellIndent()

let b:undo_indent = get(b:, 'undo_indent', 'setlocal smartindent<') . ' | setlocal cinoptions< indentexpr<'
