#!/bin/bash

# Script de restriction d'accès au serveur web
# Bloque l'accès entre 12h et 15h sauf pour l'utilisateur "Jonathan"

# Configuration
ALLOWED_USER="Jonathan"
RESTRICT_START_HOUR=12
RESTRICT_END_HOUR=15
LOG_FILE="/var/log/access_restrictor.log"
SERVER_PID_FILE="/tmp/flask_server.pid"

# Fonction de logging
log_message() {
    local message="$1"
    echo "[$(date '+%d/%m/%Y %H:%M:%S')] $message" >> "$LOG_FILE"
    echo "$message"  # Afficher aussi dans la console
}

# Fonction pour récupérer l'heure actuelle
get_current_hour() {
    date +%H
}

# Fonction pour récupérer l'utilisateur actuel
get_current_user() {
    whoami
}

# Fonction pour vérifier si on est en période de restriction
is_restriction_period() {
    local current_hour=$(get_current_hour)
    
    # Convertir en nombres pour la comparaison
    current_hour=$((10#$current_hour))
    
    if [[ $current_hour -ge $RESTRICT_START_HOUR && $current_hour -lt $RESTRICT_END_HOUR ]]; then
        return 0  # True - période de restriction
    else
        return 1  # False - hors période de restriction
    fi
}

# Fonction pour vérifier si l'utilisateur est autorisé
is_user_allowed() {
    local current_user=$(get_current_user)
    
    if [[ "$current_user" == "$ALLOWED_USER" ]]; then
        return 0  # True - utilisateur autorisé
    else
        return 1  # False - utilisateur non autorisé
    fi
}

# Fonction pour arrêter le serveur web
stop_web_server() {
    log_message "🛑 Tentative d'arrêt du serveur web..."
    
    # Méthode 1: Via le PID file
    if [[ -f "$SERVER_PID_FILE" ]]; then
        local pid=$(cat "$SERVER_PID_FILE")
        if kill -0 "$pid" 2>/dev/null; then
            kill "$pid"
            log_message "✅ Serveur arrêté via PID file (PID: $pid)"
            rm -f "$SERVER_PID_FILE"
            return 0
        fi
    fi
    
    # Méthode 2: Recherche par processus
    local flask_pids=$(pgrep -f "python.*app.py" || pgrep -f "flask" || echo "")
    
    if [[ -n "$flask_pids" ]]; then
        for pid in $flask_pids; do
            if kill -0 "$pid" 2>/dev/null; then
                kill "$pid"
                log_message "✅ Serveur arrêté (PID: $pid)"
            fi
        done
        return 0
    else
        log_message "ℹ️  Aucun serveur web en cours d'exécution trouvé"
        return 1
    fi
}

# Fonction pour démarrer le serveur web
start_web_server() {
    log_message "🚀 Tentative de démarrage du serveur web..."
    
    # Vérifier si le serveur est déjà en cours d'exécution
    if pgrep -f "python.*app.py" > /dev/null || pgrep -f "flask" > /dev/null; then
        log_message "ℹ️  Serveur web déjà en cours d'exécution"
        return 0
    fi
    
    # Démarrer le serveur
    cd /home/$(get_current_user)/Documents/web-server 2>/dev/null || cd /opt/web-server 2>/dev/null || cd . 2>/dev/null
    
    if [[ -f "app.py" ]]; then
        # Démarrer en arrière-plan et sauvegarder le PID
        nohup python3 app.py > /dev/null 2>&1 &
        local pid=$!
        echo $pid > "$SERVER_PID_FILE"
        log_message "✅ Serveur web démarré (PID: $pid)"
        return 0
    else
        log_message "❌ Fichier app.py non trouvé"
        return 1
    fi
}

# Fonction pour bloquer l'accès
block_access() {
    local current_user=$(get_current_user)
    local current_hour=$(get_current_hour)
    
    log_message "🚫 Accès bloqué pour l'utilisateur: $current_user (Heure: ${current_hour}h)"
    
    # Arrêter le serveur web
    stop_web_server
    
    # Empêcher le démarrage manuel
    log_message "🔒 Mise en place de la restriction d'accès..."
    
    exit 1
}

# Fonction pour autoriser l'accès
allow_access() {
    local current_user=$(get_current_user)
    local current_hour=$(get_current_hour)
    
    log_message "✅ Accès autorisé pour l'utilisateur: $current_user (Heure: ${current_hour}h)"
    
    # Démarrer le serveur web s'il n'est pas déjà en cours
    start_web_server
    
    exit 0
}

# Fonction principale
main() {
    log_message "🔍 Vérification des restrictions d'accès..."
    
    # Afficher les informations de débogage
    local current_user=$(get_current_user)
    local current_hour=$(get_current_hour)
    
    log_message "👤 Utilisateur actuel: $current_user"
    log_message "🕐 Heure actuelle: ${current_hour}h"
    log_message "⏰ Période de restriction: ${RESTRICT_START_HOUR}h - ${RESTRICT_END_HOUR}h"
    log_message "👑 Utilisateur autorisé: $ALLOWED_USER"
    
    # Vérifier si on est en période de restriction
    if is_restriction_period; then
        log_message "📅 Période de restriction active"
        
        # Vérifier si l'utilisateur est autorisé
        if is_user_allowed; then
            log_message "🎯 Utilisateur dans la liste autorisée"
            allow_access
        else
            log_message "❌ Utilisateur NON autorisé pendant la période de restriction"
            block_access
        fi
    else
        log_message "🌙 Hors période de restriction - accès libre"
        allow_access
    fi
}

# Gestion des erreurs
handle_error() {
    log_message "💥 Erreur dans le script: $1"
    exit 1
}

# Trap pour les erreurs
trap 'handle_error "Script interrompu"' SIGINT SIGTERM
trap 'handle_error "Erreur à la ligne $LINENO"' ERR

# Vérification des privilèges
if [[ $EUID -eq 0 ]]; then
    log_message "⚠️  Exécution en tant que root détectée"
fi

# Vérification de la configuration
if [[ ! -d "$(dirname "$LOG_FILE")" ]]; then
    mkdir -p "$(dirname "$LOG_FILE")"
    log_message "📁 Création du répertoire de logs"
fi

# Exécution principale
main