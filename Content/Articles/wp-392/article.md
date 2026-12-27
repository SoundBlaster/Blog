---
title: Как запускать 32-битные приложения в macOS Big Sur (почти)
date: 2021-01-02
path: /2021/01/02/как-запускать-32-битные-приложения-в-macos-big-sur/
topic: macOS
---

С выходом Catalina остро встала проблема с приложениям для macOS, которые более не обновляются разработчиками по той или иной причине.

С выходом Big Sur проблема только усугубилась, так как Apple без зазрения совести отбрасывает всё бренное и отсталое на своём пути в светлое будущее.

Если у тех, кто работает с такими неподдерживаемыми приложениями давно, ещё есть возможность осознанно не обновлять macOS, то у тех, кто приобретает новые маки такой возможности просто нет.

Неужели нужно покупать на вторичном рынке старый мак ради нескольких приложений? Нет.

Для этого сразу к делу:
1) Для начала [отключаем SIP](https://developer.apple.com/documentation/security/disabling_and_enabling_system_integrity_protection?language=objc) в вашей macOS Big Sur (это вынужденная мера, постоянно работать с выключенным SIP крайне не рекомендуется!!!)
2) Качаем и устанавливаем на Big Sur 11.1 виртуальную машину VirtualBox [версии 6.1.17+](https://www.virtualbox.org/wiki/Testbuilds)
3) Перезагружаем мак
4) Скачиваем образ DMG для macOS Mojave и [создаём из него ISO](https://www.geekrar.com/how-to-create-macos-high-sierra-iso-file/) образ
5) Создаём виртуальную машину по [инструкции](https://www.geekrar.com/install-macos-high-sierra-on-virtualbox-on-macos-catalina/)
6) Запускаем и устанавливаем macOS Mojave внутри виртуальной машины VirtualBox
7) Все приложения, несовместимые с Big Sur, с большой долей вероятности запустятся в виртуальной Mojave

[![macOS Mojave on macOS Big Sur in VirtualBox](/media/2021/01/Screenshot-2021-01-02-at-02.01.45-1024x738.png)](/media/2021/01/Screenshot-2021-01-02-at-02.01.45.png)

После установки (долгой) можно изменить разрешение экрана виртуальной машины командами в Терминале:

`cd /Applications/VirtualBox.app/Contents/MacOS`\
и\
`VBoxManage setextradata "High Sierra" VBoxInternal2/EfiGraphicsResolution 1920x1080`

После обязательно установите [Guest Additions](https://stackoverflow.com/a/54186352/602249).
