# Input

The concepts of the input of an account that every role reading the keyboard or the pointer shares.
`structures.exception` is the exception of the input that a role states where its program differs
from every other program of its user: the `keyboard` by its `model`, its `layout`, its `variant`,
its `options`, its `repetition`, its `delay` and its `rate`, and its `bindings`, and the `pointer`
by its `acceleration` and its `natural_scrolling`, every field optional and left out by default. Each of
the two is an option, an empty exception by default, and `null`, such as `pointer = null`,
declines that concern for the role, so its program retains its own default. A role port that reads the input states it as its setting `input`, and its adapter binds
each with the interface it reads through `concern`.

`structures.bindings` states the key bindings an account prefers in every program that offers more
than one set of them: its `style`, `vim_style`, the keys of vim, such as `h`, `j`, `k` and `l` to
move, or `standard_style`, the keys a program binds by itself, none by default, so every program
retains its own. The keyboard of a flavor states it in its setting `bindings`, and an exception of a
role states it in its `keyboard`.
