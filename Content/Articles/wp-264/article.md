---
title: JavaScript
date: 2017-10-08
path: /2017/10/08/javascript/
topic: Разработка
summary: Почему typeof NaN возвращает number и как isNaN ведёт себя с нулём и undefined. Шутка про типы в JavaScript.
---

Немножко юмора\
`const a = 0\
const b = undefined\
const c = 1 / 'a'\
console.log(isNaN(a), a, typeof a)\
console.log(isNaN(b), b, typeof b)\
console.log(isNaN(c), c, typeof c)\`\
Консоль:\
`false 0 "number"\
true undefined "undefined"\
true NaN "number"\`\
То есть Not a Number имеет тип number! ?

И бонусом весёлое видео:\
[Открыть видео](https://www.youtube.com/embed/SB3VFaznrcs)

P.S. Не стоит воспринимать эту запись слишком серьёзно.
