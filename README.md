# Waydroid Installation - Quick Start

## 📦 Super einfach in 3 Schritten!

```
┌─────────────────────────────────────────────────────────┐
│  SCHRITT 1: Skript starten                              │
└─────────────────────────────────────────────────────────┘

$ chmod +x install_waydroid.sh
$ ./install_waydroid.sh

→ Skript läuft automatisch durch
→ Falls Module fehlen: Installiert automatisch
→ Fordert zum Neustart auf


┌─────────────────────────────────────────────────────────┐
│  SCHRITT 2: Neustart (nur falls nötig!)                 │
└─────────────────────────────────────────────────────────┘

$ sudo reboot

→ System startet neu
→ Module werden geladen


┌─────────────────────────────────────────────────────────┐
│  SCHRITT 3: Skript erneut starten                       │
└─────────────────────────────────────────────────────────┘

$ ./install_waydroid.sh

→ Erkennt automatisch: Resume nach Reboot
→ Prüft Module
→ Installiert Waydroid
→ Konfiguriert alles
→ FERTIG! ✅
```

---

## 🎮 So startest du dann Instagram:

```bash
# Waydroid UI öffnen
$ waydroid show-full-ui

# Play Store öffnen (wenn GAPPS installiert)
# → Instagram suchen & installieren

# Oder: APK installieren
$ waydroid app install Instagram.apk

# Instagram starten
$ waydroid app launch com.instagram.android
```

---

## ⏱️ Zeitaufwand

```
Erste Ausführung:    5-8 Minuten  ←─┐
Neustart:            1-2 Minuten     │  Einmalig!
Zweite Ausführung:   3-5 Minuten  ←─┘

Gesamt:              ~10-15 Minuten

Danach: Instagram am Desktop! 🎉
```

---

## ❓ FAQ Ultra-Short

**Q: Brauche ich 2 Skripte?**
A: NEIN! Nur `install_waydroid.sh`

**Q: Warum 2x ausführen?**
A: Nur falls Module fehlen → Neustart nötig → Dann weiter

**Q: Was wenn Module schon da sind?**
A: Dann läuft alles in EINEM Durchgang!

**Q: Ist es schwierig?**
A: NEIN! Skript macht alles automatisch!

**Q: Sicher für mein System?**
A: JA! Alles in Container, kein Risiko!

**Q: Kann ich es wieder entfernen?**
A: JA! `./uninstall_waydroid.sh`

---

## 🎯 TL;DR

```bash
./install_waydroid.sh    # Start
[Neustart falls gefragt]
./install_waydroid.sh    # Finish
waydroid show-full-ui    # Use it!
```

**Das war's!** 🚀
