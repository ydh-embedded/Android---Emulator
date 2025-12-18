#!/bin/bash

################################################################################
# Waydroid Installation Script für CachyOS
# 
# Beschreibung: Installiert und konfiguriert Waydroid (Android Container)
#               für vollständige Android-App Unterstützung auf Linux
#
# Autor: YDH-embedded
# Datum: 18.12.2024
# System: CachyOS (Arch Linux)
################################################################################

set -e  # Exit bei Fehler

# State-File für Resume nach Reboot
STATE_FILE="/tmp/waydroid_install_state"

# Farben für Output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Logging
log_info() {
    echo -e "${BLUE}[INFO]${NC} $1"
}

log_success() {
    echo -e "${GREEN}[SUCCESS]${NC} $1"
}

log_warning() {
    echo -e "${YELLOW}[WARNING]${NC} $1"
}

log_error() {
    echo -e "${RED}[ERROR]${NC} $1"
}

# Banner
clear
echo "════════════════════════════════════════════════════════════"
echo "  Waydroid Installation für CachyOS"
echo "  Android Container auf Linux"
echo "════════════════════════════════════════════════════════════"
echo ""
echo "ℹ️  Info: Falls Kernel-Module fehlen, werden diese automatisch"
echo "   installiert. Ein Neustart ist dann erforderlich."
echo "   Das Skript setzt danach automatisch fort."
echo ""

# Prüfe ob Resume nach Reboot
if [ -f "$STATE_FILE" ]; then
    RESUME_STATE=$(cat "$STATE_FILE")
    log_info "Resume nach Neustart erkannt: $RESUME_STATE"
    echo ""
    
    if [ "$RESUME_STATE" == "MODULES_INSTALLED" ]; then
        log_info "Kernel-Module sollten jetzt verfügbar sein..."
        log_info "Prüfe Module..."
        
        if lsmod | grep -q binder_linux; then
            log_success "Module erfolgreich geladen! ✓"
            rm -f "$STATE_FILE"
            echo ""
            log_info "Setze Installation fort..."
            sleep 2
            # Spring zu Schritt 7 (Waydroid-Installation)
            SKIP_MODULE_INSTALL=true
        else
            log_error "Module noch nicht geladen nach Neustart!"
            log_error "Bitte manuell prüfen:"
            echo "  $ lsmod | grep binder"
            echo "  $ dkms status"
            exit 1
        fi
    fi
fi

################################################################################
# Schritt 1: System-Checks
################################################################################

log_info "Führe System-Checks durch..."

# Check: Root-Rechte
if [ "$EUID" -eq 0 ]; then 
    log_error "Bitte NICHT als root ausführen!"
    log_info "Nutze: ./install_waydroid.sh"
    exit 1
fi

# Check: Wayland
if [ "$XDG_SESSION_TYPE" != "wayland" ]; then
    log_warning "Du nutzt keine Wayland-Session!"
    log_warning "Aktuelle Session: $XDG_SESSION_TYPE"
    log_warning "Waydroid benötigt Wayland!"
    echo ""
    read -p "Trotzdem fortfahren? (y/N): " -n 1 -r
    echo
    if [[ ! $REPLY =~ ^[Yy]$ ]]; then
        log_info "Installation abgebrochen."
        exit 1
    fi
fi

# Check: Internet-Verbindung
if ! ping -c 1 archlinux.org &> /dev/null; then
    log_error "Keine Internet-Verbindung!"
    exit 1
fi

log_success "System-Checks abgeschlossen"
echo ""

################################################################################
# Schritt 2: Kernel-Module prüfen
################################################################################

log_info "Prüfe Kernel-Module..."

# Benötigte Module
REQUIRED_MODULES=("binder_linux" "ashmem_linux")
MISSING_MODULES=()

for module in "${REQUIRED_MODULES[@]}"; do
    if ! lsmod | grep -q "$module"; then
        MISSING_MODULES+=("$module")
    fi
done

if [ ${#MISSING_MODULES[@]} -gt 0 ]; then
    log_warning "Fehlende Kernel-Module: ${MISSING_MODULES[*]}"
    log_info "Diese werden automatisch geladen..."
fi

log_success "Kernel-Check abgeschlossen"
echo ""

################################################################################
# Schritt 3: yay installieren (falls nicht vorhanden)
################################################################################

if ! command -v yay &> /dev/null; then
    log_info "yay nicht gefunden. Installiere yay..."
    
    cd /tmp
    git clone https://aur.archlinux.org/yay.git
    cd yay
    makepkg -si --noconfirm
    cd ..
    rm -rf yay
    
    log_success "yay installiert"
else
    log_success "yay bereits installiert"
fi
echo ""

################################################################################
# Schritt 4: Kernel-Module installieren (falls nicht vorhanden)
################################################################################

if [ "$SKIP_MODULE_INSTALL" != true ]; then
    log_info "Prüfe Kernel-Module..."

    # Teste ob Module bereits im Kernel sind
    if ! modinfo binder_linux &>/dev/null && ! modinfo ashmem_linux &>/dev/null; then
        log_warning "Kernel-Module nicht gefunden im aktuellen Kernel!"
        log_info "Installiere binder_linux-dkms..."
        echo ""
        
        log_info "[1/3] Installiere linux-headers..."
        yay -S --needed --noconfirm linux-headers
        
        log_info "[2/3] Installiere DKMS..."
        yay -S --needed --noconfirm dkms
        
        log_info "[3/3] Installiere binder_linux-dkms aus AUR..."
        yay -S --needed --noconfirm binder_linux-dkms
        
        log_success "DKMS-Module installiert"
        
        # State setzen für Resume nach Reboot
        echo "MODULES_INSTALLED" > "$STATE_FILE"
        
        echo ""
        log_warning "═══════════════════════════════════════════════════════"
        log_warning "  ⚠️  NEUSTART ERFORDERLICH!"
        log_warning "═══════════════════════════════════════════════════════"
        echo ""
        log_info "Die Kernel-Module müssen nach Installation neu geladen werden."
        log_info "Das Skript wird nach dem Neustart automatisch fortgesetzt!"
        echo ""
        log_info "Nach dem Neustart einfach erneut ausführen:"
        log_info "  $ ./install_waydroid.sh"
        echo ""
        
        read -p "Jetzt neustarten? (y/N): " -n 1 -r
        echo
        if [[ $REPLY =~ ^[Yy]$ ]]; then
            log_info "System wird neu gestartet..."
            sleep 2
            sudo reboot
        else
            log_info "Bitte manuell neustarten mit: sudo reboot"
            log_info "Danach: ./install_waydroid.sh"
            exit 0
        fi
    else
        log_success "Kernel-Module bereits vorhanden"
    fi
else
    log_success "Kernel-Module bereits installiert (Resume nach Reboot)"
fi

echo ""

################################################################################
# Schritt 5: Waydroid installieren
################################################################################

log_info "Installiere Waydroid..."

# Hauptpaket
yay -S --needed --noconfirm waydroid

# Zusätzliche Pakete
yay -S --needed --noconfirm \
    python-pyclip \
    lxc \
    nftables

log_success "Waydroid installiert"
echo ""

################################################################################
# Schritt 6: Kernel-Module laden und konfigurieren
################################################################################

log_info "Konfiguriere Kernel-Module..."

# Module beim Boot laden konfigurieren
if [ ! -f /etc/modules-load.d/waydroid.conf ]; then
    log_info "Erstelle /etc/modules-load.d/waydroid.conf..."
    echo "binder_linux" | sudo tee /etc/modules-load.d/waydroid.conf > /dev/null
    echo "ashmem_linux" | sudo tee -a /etc/modules-load.d/waydroid.conf > /dev/null
    log_success "Module werden beim Boot automatisch geladen"
else
    log_success "Module-Config existiert bereits"
fi

# Versuche Module zu laden (falls noch nicht geladen)
if ! lsmod | grep -q binder_linux; then
    log_info "Lade Module manuell..."
    sudo modprobe binder_linux 2>/dev/null || log_warning "binder_linux konnte nicht geladen werden (normal nach DKMS-Install)"
    sudo modprobe ashmem_linux 2>/dev/null || log_warning "ashmem_linux konnte nicht geladen werden (normal nach DKMS-Install)"
fi

# Finale Prüfung
if lsmod | grep -q binder_linux && lsmod | grep -q ashmem_linux; then
    log_success "Alle Kernel-Module geladen! ✓"
else
    log_error "Kernel-Module konnten nicht geladen werden!"
    log_error "Mögliche Ursachen:"
    echo "  1. DKMS-Module noch nicht gebaut"
    echo "  2. Kernel-Version inkompatibel"
    echo ""
    log_info "Prüfe DKMS-Status:"
    dkms status
    echo ""
    log_error "Bitte System neustarten und erneut versuchen!"
    exit 1
fi

echo ""

################################################################################
# Schritt 7: Waydroid Container starten
################################################################################

# Prüfe nochmal ob Module geladen sind
if ! lsmod | grep -q binder_linux; then
    log_error "Kernel-Module nicht geladen!"
    log_error "Bitte System neustarten und Skript erneut ausführen!"
    exit 1
fi

log_info "Starte Waydroid Container-Service..."

# Service enablen und starten
sudo systemctl enable --now waydroid-container.service

# Kurz warten
sleep 2

# Status prüfen
if systemctl is-active --quiet waydroid-container.service; then
    log_success "Container-Service läuft"
else
    log_error "Container-Service konnte nicht gestartet werden"
    log_info "Prüfe: systemctl status waydroid-container.service"
    exit 1
fi

echo ""

################################################################################
# Schritt 8: Waydroid initialisieren
################################################################################

log_info "Initialisiere Waydroid..."
log_warning "Dies kann 5-10 Minuten dauern (Download ~800MB)..."
echo ""

# Frage nach Android-Version
echo "Welches Android-Image möchtest du?"
echo "1) Android 11 (Standard, empfohlen)"
echo "2) Android 11 + Google Apps (größer, mehr Features)"
echo ""
read -p "Wähle [1/2]: " -n 1 -r
echo ""

if [[ $REPLY == "2" ]]; then
    log_info "Installiere Android 11 mit Google Apps..."
    sudo waydroid init -s GAPPS
else
    log_info "Installiere Android 11 (Standard)..."
    sudo waydroid init
fi

log_success "Waydroid initialisiert"
echo ""

################################################################################
# Schritt 9: Waydroid Session starten
################################################################################

log_info "Starte Waydroid Session..."

# Session im Hintergrund starten
waydroid session start &
WAYDROID_PID=$!

# Warten bis Session bereit ist
log_info "Warte auf Waydroid..."
sleep 5

if ps -p $WAYDROID_PID > /dev/null; then
    log_success "Waydroid Session läuft"
else
    log_error "Waydroid Session konnte nicht gestartet werden"
    exit 1
fi

echo ""

################################################################################
# Schritt 10: Post-Installation
################################################################################

log_info "Führe Post-Installation durch..."

# Waydroid Properties optimieren
log_info "Optimiere Waydroid Einstellungen..."

# Multi-Window aktivieren (für bessere Desktop-Integration)
waydroid prop set persist.waydroid.multi_windows true 2>/dev/null || true

# Höhere Auflösung
waydroid prop set persist.waydroid.width 1920 2>/dev/null || true
waydroid prop set persist.waydroid.height 1080 2>/dev/null || true

log_success "Einstellungen optimiert"
echo ""

################################################################################
# Schritt 11: Systemd User Service erstellen (optional)
################################################################################

log_info "Erstelle Systemd User Service für Auto-Start..."

mkdir -p ~/.config/systemd/user/

cat > ~/.config/systemd/user/waydroid-session.service << 'EOF'
[Unit]
Description=Waydroid Session
After=graphical-session.target

[Service]
Type=simple
ExecStart=/usr/bin/waydroid session start
Restart=on-failure

[Install]
WantedBy=default.target
EOF

# User-Service enablen (optional)
read -p "Waydroid automatisch beim Login starten? (y/N): " -n 1 -r
echo
if [[ $REPLY =~ ^[Yy]$ ]]; then
    systemctl --user enable waydroid-session.service
    log_success "Auto-Start aktiviert"
else
    log_info "Auto-Start übersprungen"
fi

echo ""

################################################################################
# Schritt 12: Firewall konfigurieren (falls aktiv)
################################################################################

log_info "Prüfe Firewall-Konfiguration..."

if systemctl is-active --quiet firewalld; then
    log_info "Firewalld erkannt, konfiguriere..."
    sudo firewall-cmd --zone=trusted --add-interface=waydroid0 --permanent
    sudo firewall-cmd --reload
    log_success "Firewall konfiguriert"
elif systemctl is-active --quiet ufw; then
    log_info "UFW erkannt, konfiguriere..."
    sudo ufw allow from 192.168.240.0/24
    log_success "Firewall konfiguriert"
else
    log_info "Keine aktive Firewall erkannt"
fi

echo ""

################################################################################
# Installation abgeschlossen
################################################################################

# State-File aufräumen
rm -f "$STATE_FILE"

clear
echo "════════════════════════════════════════════════════════════"
echo -e "${GREEN}  ✓ Waydroid Installation erfolgreich!${NC}"
echo "════════════════════════════════════════════════════════════"
echo ""
echo "🚀 NÄCHSTE SCHRITTE:"
echo ""
echo "1. Waydroid UI starten:"
echo "   waydroid show-full-ui"
echo ""
echo "2. Oder Waydroid App-Drawer:"
echo "   waydroid app list"
echo "   waydroid app install /pfad/zur/app.apk"
echo ""
echo "3. Instagram installieren:"
echo "   - Öffne Waydroid"
echo "   - Google Play Store (falls GAPPS installiert)"
echo "   - Oder APK von APKMirror herunterladen"
echo ""
echo "════════════════════════════════════════════════════════════"
echo "📝 WICHTIGE BEFEHLE:"
echo "════════════════════════════════════════════════════════════"
echo ""
echo "Waydroid UI starten:"
echo "  $ waydroid show-full-ui"
echo ""
echo "Waydroid Session manuell starten:"
echo "  $ waydroid session start"
echo ""
echo "Waydroid Session stoppen:"
echo "  $ waydroid session stop"
echo ""
echo "Apps installieren (APK):"
echo "  $ waydroid app install app.apk"
echo ""
echo "Apps auflisten:"
echo "  $ waydroid app list"
echo ""
echo "App starten:"
echo "  $ waydroid app launch com.instagram.android"
echo ""
echo "Container neustarten:"
echo "  $ sudo systemctl restart waydroid-container"
echo ""
echo "════════════════════════════════════════════════════════════"
echo "🔧 KONFIGURATION:"
echo "════════════════════════════════════════════════════════════"
echo ""
echo "Config-Datei:"
echo "  ~/.local/share/waydroid/waydroid.cfg"
echo ""
echo "Multi-Window aktiviert: ✓"
echo "Auflösung: 1920x1080"
echo ""
echo "════════════════════════════════════════════════════════════"
echo "⚠️  BEKANNTE PROBLEME & LÖSUNGEN:"
echo "════════════════════════════════════════════════════════════"
echo ""
echo "Problem: 'Failed to get service waydroidplatform'"
echo "Lösung:"
echo "  $ sudo systemctl restart waydroid-container"
echo "  $ waydroid session stop"
echo "  $ waydroid session start"
echo ""
echo "Problem: Apps starten nicht"
echo "Lösung:"
echo "  $ waydroid upgrade"
echo ""
echo "Problem: Keine Internet-Verbindung in Apps"
echo "Lösung:"
echo "  $ sudo systemctl restart waydroid-container"
echo ""
echo "════════════════════════════════════════════════════════════"
echo "📱 INSTAGRAM INSTALLIEREN:"
echo "════════════════════════════════════════════════════════════"
echo ""
if [[ $REPLY == "2" ]]; then
    echo "✓ Google Play Store verfügbar!"
    echo ""
    echo "1. Waydroid öffnen: waydroid show-full-ui"
    echo "2. Play Store öffnen"
    echo "3. Mit Google Account anmelden"
    echo "4. Instagram suchen und installieren"
else
    echo "Manual APK Installation:"
    echo ""
    echo "1. Instagram APK herunterladen:"
    echo "   https://www.apkmirror.com/apk/instagram/instagram-instagram/"
    echo ""
    echo "2. APK installieren:"
    echo "   waydroid app install ~/Downloads/Instagram.apk"
    echo ""
    echo "3. Instagram starten:"
    echo "   waydroid app launch com.instagram.android"
fi
echo ""
echo "════════════════════════════════════════════════════════════"
echo "📊 SYSTEM-INFO:"
echo "════════════════════════════════════════════════════════════"
echo ""
echo "Waydroid Version: $(waydroid --version 2>/dev/null || echo 'N/A')"
echo "Kernel-Module: $(lsmod | grep -E 'binder|ashmem' | wc -l)/2 geladen"
echo "Container-Status: $(systemctl is-active waydroid-container.service)"
echo "Session: $(ps aux | grep -v grep | grep 'waydroid session' &>/dev/null && echo 'Running' || echo 'Stopped')"
echo ""
echo "════════════════════════════════════════════════════════════"
echo ""
echo "Installation abgeschlossen! 🎉"
echo ""
echo "Viel Erfolg mit Instagram auf dem Desktop! 📸"
echo ""
