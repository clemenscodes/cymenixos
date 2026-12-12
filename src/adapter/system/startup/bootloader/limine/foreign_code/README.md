# Foreign code of limine

`terminal.conf` is the part of the header of `limine.conf` that colours the terminal of limine
where the flavor states a theme. Every `@name@` of a colour of the palette is replaced by that
colour as its six digits alone, without its leading `#` and its transparency, since limine reads a
colour as `RRGGBB` and reads eight digits as `TTRRGGBB`.
