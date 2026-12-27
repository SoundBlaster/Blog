---
title: Xcode. Ошибка доступа к DerivedData ‘No such file or directory’
date: 2016-03-24
path: /2016/03/24/xcode-ошибка-доступа-к-deriveddata-no-such-file-or-directory/
topic: macOS
summary: Что проверить в правах доступа к папке DerivedData при предупреждениях Xcode о пропавших файлах ModuleCache.
---

Если вы столкнулись с подобными предупреждениями при сборке проекта в Xcode:

```
(null): warning: /Users/username/Library/Developer/Xcode/DerivedData/ModuleCache/21FMZF99WFBV9/UIKit-2LM3EQU7VVY4O.pcm: No such file or directory
```

То решить проблему очень просто. Скорее всего по какой-то причине «испортились» права на папку DerivedData. Чтобы их восстановить, достаточно зайти в Настройки Xcode, выбрать Locations и у пункта Derived Data переключить туда-обратно тип с Default на Custom или Relative. Права восстановятся, предупреждение уйдет.
