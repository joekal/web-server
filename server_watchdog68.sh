#!/bin/bash

# Configuration
SERVER_PORT="14000"
SERVER_APP="app.py"
SERVER_DIR=$(pwd)
LOG_FILE="server_watchdog68.log"
MAX_RETRIES=3
CHECK_INTERVAL=10  # secondes

# Fonction de logging
log() {
    echo "[$(date '+%d/%m/%Y %H:%M:%S')] $1" | tee -a "$LOG_FILE"
}

# Fonction pour vérifier si le serveur est en marche
check_server() {
    if curl -s "http://localhost:$SERVER_PORT" > /dev/null 2>&1; then
        return 0  # Serveur en ligne
    else
        return 1  # Serveur hors ligne
    fi
}

# Fonction pour trouver le PID du serveur
find_server_pid() {
    pgrep -f "python.*$SERVER_APP" || echo ""
}

# Fonction pour démarrer le serveur
start_server() {
    log "🚀 Démarrage du serveur Flask..."
    
    # Vérifier si on est dans le bon répertoire
    cd "$SERVER_DIR" || {
        log "❌ Impossible d'accéder au répertoire: $SERVER_DIR"
        return 1
    }
    
    # Vérifier si l'application existe
    if [[ ! -f "$SERVER_APP" ]]; then
        log "❌ Fichier $SERVER_APP non trouvé dans $SERVER_DIR"
        return 1
    fi
    
    # Vérifier l'environnement virtuel
    if [[ -d "venv" ]]; then
        log "🔧 Activation de l'environnement virtuel..."
        source venv/bin/activate
    fi
    
    # Démarrer le serveur dans un nouveau terminal si disponible
    if command -v gnome-terminal > /dev/null 2>&1; then
        log "📟 Lancement dans un nouveau terminal GNOME..."
        gnome-terminal --title="Flask Server" -- bash -c "
            cd '$SERVER_DIR'
            if [ -d 'venv' ]; then
                source venv/bin/activate
            fi
            echo '🚀 Serveur Flask démarré sur le port $SERVER_PORT'
            echo '📁 Répertoire: $SERVER_DIR'
            echo '⏰ Date: $(date)'
            echo '----------------------------------------'
            python3 '$SERVER_APP'
            echo '❌ Serveur arrêté. Appuyez sur Entrée pour fermer...'
            read
        " &
    elif command -v xterm > /dev/null 2>&1; then
        log "📟 Lancement dans xterm..."
        xterm -title "Flask Server" -e bash -c "
            cd '$SERVER_DIR'
            if [ -d 'venv' ]; then
                source venv/bin/activate
            fi
            echo '🚀 Serveur Flask démarré sur le port $SERVER_PORT'
            echo '📁 Répertoire: $SERVER_DIR'
            echo '⏰ Date: $(date)'
            echo '----------------------------------------'
            python3 '$SERVER_APP'
            echo '❌ Serveur arrêté. Appuyez sur Entrée pour fermer...'
            read
        " &
    elif command -v konsole > /dev/null 2>&1; then
        log "📟 Lancement dans Konsole..."
        konsole --new-tab --title "Flask Server" -e bash -c "
            cd '$SERVER_DIR'
            if [ -d 'venv' ]; then
                source venv/bin/activate
            fi
            echo '🚀 Serveur Flask démarré sur le port $SERVER_PORT'
            echo '📁 Répertoire: $SERVER_DIR'
            echo '⏰ Date: $(date)'
            echo '----------------------------------------'
            python3 '$SERVER_APP'
            echo '❌ Serveur arrêté. Appuyez sur Entrée pour fermer...'
            read
        " &
    else
        log "📟 Lancement en arrière-plan (pas de terminal disponible)..."
        # Démarrer en arrière-plan avec logging
        nohup python3 "$SERVER_APP" > server_output.log 2>&1 &
    fi
    
    # Attendre un peu que le serveur démarre
    sleep 1
    
    # Vérifier si le serveur a bien démarré
    local retries=0
    while [[ $retries -lt $MAX_RETRIES ]]; do
        if check_server; then
            local pid=$(find_server_pid)
            log "✅ Serveur démarré avec succès! PID: $pid"
            return 0
        fi
        ((retries++))
        sleep 2
    done
    
    log "❌ Échec du démarrage du serveur après $MAX_RETRIES tentatives"
    return 1
}

# Fonction pour arrêter le serveur
stop_server() {
    local pid=$(find_server_pid)
    if [[ -n "$pid" ]]; then
        log "🛑 Arrêt du serveur (PID: $pid)..."
        kill "$pid" 2>/dev/null
        sleep 3
        
        # Forcer l'arrêt si nécessaire
        if ps -p "$pid" > /dev/null 2>&1; then
            log "⚠️  Arrêt forcé du serveur..."
            kill -9 "$pid" 2>/dev/null
        fi
        
        log "✅ Serveur arrêté"
    else
        log "ℹ️  Aucun serveur en cours d'exécution trouvé"
    fi
}

# Fonction pour redémarrer le serveur
restart_server() {
    log "🔄 Redémarrage du serveur..."
    stop_server
    sleep 2
    start_server
}

# Fonction pour envoyer une notification email
send_alert() {
    local message="$1"
    log "📧 Envoi d'alerte: $message"
    
    # Utiliser la configuration existante
    if [[ -f "monitor_config.sh" ]]; then
        source monitor_config.sh
        
        python3 -c "
import smtplib
from email.mime.text import MIMEText

try:
    msg = MIMEText('''$message''')
    msg['Subject'] = '🚨 Alerte Serveur Flask'
    msg['From'] = '$SMTP_USER'
    msg['To'] = '$EMAIL_TO'
    
    server = smtplib.SMTP('smtp.gmail.com', 587)
    server.starttls()
    server.login('$SMTP_USER', '$SMTP_PASS')
    server.send_message(msg)
    server.quit()
    print('✅ Alerte envoyée')
except Exception as e:
    print(f'❌ Erreur envoi alerte: {e}')
"
    fi
}

# Fonction principale
main() {
    log "🔍 Démarrage du watchdog serveur..."
    log "📁 Répertoire: $SERVER_DIR"
    log "🌐 Port: $SERVER_PORT"
    log "📄 Application: $SERVER_APP"
    log "⏱️  Intervalle de vérification: ${CHECK_INTERVAL}s"
    
    local consecutive_failures=0
    local max_consecutive_failures=3
    
    while true; do
        local server_pid=$(find_server_pid)
        
        if check_server; then
            if [[ $consecutive_failures -gt 0 ]]; then
                log "✅ Serveur rétabli! PID: $server_pid"
                send_alert "Le serveur Flask est de nouveau en ligne sur http://localhost:$SERVER_PORT (PID: $server_pid)"
                consecutive_failures=0
            else
                log "✅ Serveur en ligne - PID: $server_pid"
            fi
        else
            ((consecutive_failures++))
            log "❌ Serveur hors ligne (échec #$consecutive_failures)"
            
            if [[ $consecutive_failures -ge $max_consecutive_failures ]]; then
                log "🚨 Tentative de redémarrage automatique..."
                send_alert "Le serveur Flask est hors ligne. Redémarrage automatique en cours..."
                
                if start_server; then
                    log "🎉 Redémarrage réussi!"
                    send_alert "Redémarrage réussi! Serveur de nouveau en ligne."
                    consecutive_failures=0
                else
                    log "💥 Échec du redémarrage"
                    send_alert "Échec du redémarrage automatique du serveur. Intervention manuelle nécessaire."
                fi
            fi
        fi
        
        # Afficher l'état toutes les 10 vérifications
        if [[ $(( $(date +%s) % (CHECK_INTERVAL * 10) )) -eq 0 ]]; then
            log "📊 Statut: Serveur $(check_server && echo 'EN LIGNE' || echo 'HORS LIGNE') - PID: ${server_pid:-N/A}"
        fi
        
        sleep "$CHECK_INTERVAL"
    done
}

# Gestion des signaux
cleanup() {
    log "🛑 Arrêt du watchdog..."
    exit 0
}

trap cleanup SIGINT SIGTERM

# Vérifications initiales
if [[ ! -f "$SERVER_APP" ]]; then
    echo "❌ Erreur: $SERVER_APP non trouvé dans le répertoire courant"
    echo "💡 Conseil: Exécutez ce script depuis le répertoire de votre application Flask"
    exit 1
fi

if ! command -v python3 > /dev/null 2>&1; then
    echo "❌ Erreur: Python3 n'est pas installé"
    exit 1
fi

# Démarrer le watchdog
main