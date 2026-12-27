---
title: Обуздать IB Designables и Xcode
date: 2016-02-27
path: /2016/02/27/обуздать-ib-designables-и-xcode/
topic: Xcode
---

Если у вас стали сыпаться ошибки или предупреждения о том, что в Interface Builder есть проблемы с элементами, которые должны отрисовываться через Live Rendering, например:

```
IB Designables: Failed to render instance of MyClass: dlopen(MyFramework.framework, 1): Library not loaded: /Library/Frameworks/MyFramework.framework/MyFramework Referenced from: MyFramework.framework Reason: image not found
```

или что-то про невозможность назначить по указанному key-path какое-либо значение, то можно воспользоваться [этим решением](http://stackoverflow.com/a/26812639/602249):

1. Удалить derived data вашего проекта, они находятся в подпапке по пути `~/Library/Developer/Xcode/DerivedData`
2. Очистить текущий билд командой Product > Clean (⌘⇧K)
3. Собрать проект снова (⌘B)
4. В сторибоарде или xib перейти в меню Editor и нажать Refresh All Views

После этого ошибки и предупреждения должны уйти.
