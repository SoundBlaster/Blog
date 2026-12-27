---
title: Применение макросов к модификаторам в SwiftUI
date: 2020-08-22
path: /2020/08/22/альтернатива-макросам-в-swiftui/
topic: SwiftUI
---

В прошлой статье о разработке приложений на SwiftUI я использовал следующий [макрос](https://www.hackingwithswift.com/example-code/catalyst/how-to-detect-your-ios-app-is-running-on-macos-catalyst) вокруг блок кода, чтобы он соответсвенно присутствовал только в сборке под Catalyst:

```
#if targetEnvironment(macCatalyst) if let titlebar = windowScene.titlebar { titlebar.titleVisibility = .hidden titlebar.toolbar = nil } #endif
```

Подобных макросов в Swift и SwiftUI несколько, например, есть еще

```
#if os(iOS)
...
#endif
```

Так как не все API в SwiftUI доступны на всех платформах, то макросы оказываются крайне полезными. Приведу живой пример: `focusable` – это `модификатор,` недоступный на iOS.

```
@available(macOS 10.15, tvOS 13.0, watchOS 6.0, *)
@available(iOS, unavailable)
extension View {
    public func focusable(_ isFocusable: Bool = true, onFocusChange: @escaping (Bool) -> Void = { _ in }) -> some View
}
```

Раз так, то если вы пишите код, который должен работать на всех платформах, то вам необходимо обернуть этот модификатор проверяющим макросом.

Да вот беда: сделать этого нельзя! Подобные строки добавленные в цепочку модификаторов вызывают ошибку компиляции:

```
var body: some View {
    ZStack {
        ...
    }
#if !os(iOS) /// -> Unexpected platform condition (expected 'os', 'arch', or 'swift')
    .focusable()
#endif
}
```

Как же быть? Выход есть, его не может не быть! Чтобы не повторяться в коде, достаточно сделать небольшой хэлпер с помощью протокола ViewModifier, в примитивном виде он может быть таким:

```
struct FocusableView: ViewModifier {
    func body(content: Content) -> some View {
        #if os(iOS)
        return content
        #else
        return content
            .focusable()
        #endif
    }
}
```

Теперь ваш оригинальный код компонента не требуется дублировать или оборачивать в излишние проверки:

```
var body: some View {
    ZStack {
        ...
    }
    .modifier(FocusableView())
}
```

Точно такой же подход я практикую со всеми другими модификаторами, доступными в зависимости от платформы. Легко и просто!
