---
title: Ошибка “Missing iOS Distribution signing identity for …”
date: 2016-03-04
path: /2016/03/04/ошибка-missing-ios-distribution-signing-identity-for/
topic: Xcode
---

Если вы столкнулись в проблемой из заголовка при сборке Ad Hoc или релизной сборки проекта в Xcode, а точнее при попытке собрать ipa, провалидировать архив или отправить его в App Store, то есть простое [решение](http://stackoverflow.com/a/35401483/602249). Сама проблема кроется в том, что Apple всё сделала не так и сертификат Apple Worldwide Developer Relations вышел в тираж, у него кончился срок действия. Спасибо, Apple!

Вам необходимо [скачать](https://developer.apple.com/certificationauthority/AppleWWDRCA.cer) новый сертификат. В приложении Keychain удалить **из двух связок ключей** Вход (Login) и Система (System) удалить старые сертификаты. После установить новый и ваши собственные сертификаты станут снова валидными.
