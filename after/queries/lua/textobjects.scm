; extends

; Capture arguments that anchored patterns may miss after comments.
(arguments
  (expression) @parameter.inner)

; Variadic parameters must remain at the end of the parameter list.
((parameters
  (vararg_expression) @parameter.inner)
  (#set! @parameter.inner "swap.exclude" "true"))
