---
title: Xcode 6.4 и Alcatraz
date: 2015-07-01
path: /2015/07/01/xcode-6-4-и-alcatraz/
topic: Xcode
---

Вчера вышел в релиз новый Xcode версии 6.4\
Как обычно возникли проблемы с плагинами. В этот раз просто исчез из меню и потому перестал работать менеджер плагинов Alcatraz.\
Решение уже есть на github в issue проекта — [https://github.com/supermarin/Alcatraz/issues/307](https://github.com/supermarin/Alcatraz/issues/307)

Чтобы вернуть работоспособность плагинам и самому Alcatraz, завершите Xcode и выполните в консоли команду:

> ```
> find ~/Library/Application\ Support/Developer/Shared/Xcode/Plug-ins -name Info.plist -maxdepth 3 | xargs -I{} defaults write {} DVTPlugInCompatibilityUUIDs -array-add `defaults read /Applications/Xcode.app/Contents/Info DVTPlugInCompatibilityUUID`
> ```

Запустите Xcode, одобрите работу сторонних bundle (собственно, плагинов)  в появившемся диалоге и всё!
