setlocal nosmartindent

let b:undo_indent = get(b:, 'undo_indent', '')
let b:undo_indent .= (empty(b:undo_indent) ? '' : ' | ') . 'setlocal smartindent<'
