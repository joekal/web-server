#!/bin/bash

# Script de surveillance du serveur web Flask
# Auteur : Administrateur système
# Description : Surveille l'état du serveur Flask, journalise et gère les backups

# Configuration
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
LOG_FILE="$SCRIPT_DIR/flask_monitor.log"
BACKUP_DIR="$SCRIPT_DIR/backups"
MAX_LOG_SIZE=$((2 * 1024 * 1024))  # 2 Mo en octets
FLASK_PROCESS_NAME="flask"
FLASK_PORT="14000"

# Couleurs pour l'affichage (optionnel)
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

# Fonction de journalisation
journaliser() {
    local niveau=$1
    local message=$2
    local timestamp=$(date '+%Y-%m-%d %H:%M:%S')
    
    # Créer le répertoire de logs si nécessaire
    mkdir -p "$(dirname "$LOG_FILE")"
    
    # Écrire dans le fichier de log
    echo "[$niveau] $timestamp - $message" >> "$LOG_FILE"
    
    # Afficher en couleur dans la console (optionnel)
    case $niveau in
        "INFO")
            echo -e "${GREEN}[INFO]${NC} $timestamp - $message"
            ;;
        "WARN")
            echo -e "${YELLOW}[WARN]${NC} $timestamp - $message"
            ;;
        "ERROR")
            echo -e "${RED}[ERROR]${NC} $timestamp - $message" >&2
            ;;
        "DEBUG")
            echo -e "${BLUE}[DEBUG]${NC} $timestamp - $message"
            ;;
    esac
}

# Fonction pour vérifier si Flask est en cours d'exécution
verifier_flask() {
    journaliser "DEBUG" "Vérification de l'état du serveur Flask..."
    
    # Méthode 1: Vérifier les processus
    local processus_count=$(pgrep -f "$FLASK_PROCESS_NAME" | wc -l)
    
    # Méthode 2: Vérifier le port d'écoute
    local port_ecoute=$(netstat -tln 2>/dev/null | grep ":$FLASK_PORT " | wc -l)
    
    # Méthode 3: Vérifier avec ss (alternative à netstat)
    if command -v ss &> /dev/null; then
        local ss_port=$(ss -tln | grep ":$FLASK_PORT " | wc -l)
        port_ecoute=$((port_ecoute + ss_port))
    fi
    
    # Méthode 4: Vérifier avec curl (test de connexion)
    local curl_test=0
    if command -v curl &> /dev/null; then
        if timeout 5 curl -s "http://localhost:$FLASK_PORT" &> /dev/null; then
            curl_test=1
        fi
    fi
    
    journaliser "DEBUG" "Processus Flask: $processus_count, Port $FLASK_PORT: $port_ecoute, Test curl: $curl_test"
    
    # Déterminer le statut global
    if [[ $processus_count -gt 0 ]] || [[ $port_ecoute -gt 0 ]] || [[ $curl_test -eq 1 ]]; then
        journaliser "INFO" "Serveur Flask DÉMARRÉ (processus: $processus_count, port: $port_ecoute)"
        return 0
    else
        journaliser "ERROR" "Serveur Flask ARRÊTÉ"
        return 1
    fi
}

# Fonction pour journaliser les informations d'exécution
journaliser_statut() {
    local statut_flask=$1
    local timestamp_complet=$(date '+%Y-%m-%d %H:%M:%S')
    local date_only=$(date '+%Y-%m-%d')
    local time_only=$(date '+%H:%M:%S')
    
    # Informations système supplémentaires
    local charge_systeme=$(uptime | awk -F'load average:' '{print $2}' | xargs)
    local memoire_libre=$(free -m | awk 'NR==2{printf "%.1f%%", $4*100/$2}')
    local espace_disque=$(df / | awk 'NR==2{printf "%.1f%%", $5}')
    
    journaliser "INFO" "=== SNAPSHOT SYSTÈME ==="
    journaliser "INFO" "Date: $timestamp_complet"
    journaliser "INFO" "Statut Flask: $([ $statut_flask -eq 0 ] && echo "DÉMARRÉ" || echo "ARRÊTÉ")"
    journaliser "INFO" "Charge système: $charge_systeme"
    journaliser "INFO" "Mémoire libre: $memoire_libre"
    journaliser "INFO" "Espace disque utilisé: $espace_disque"
    
    # Journaliser les processus Flask détaillés
    local processus_flask=$(pgrep -f "$FLASK_PROCESS_NAME")
    if [[ -n "$processus_flask" ]]; then
        journaliser "INFO" "Processus Flask trouvés: $processus_flask"
        for pid in $processus_flask; do
            local cmdline=$(ps -p "$pid" -o cmd --no-headers 2>/dev/null | head -1)
            local cpu=$(ps -p "$pid" -o %cpu --no-headers 2>/dev/null | head -1)
            local mem=$(ps -p "$pid" -o %mem --no-headers 2>/dev/null | head -1)
            journaliser "DEBUG" "PID $pid: CPU=${cpu}% MEM=${mem}% CMD: $cmdline"
        done
    fi
    
    # Vérifier les connexions au port Flask
    if command -v netstat &> /dev/null; then
        local connexions=$(netstat -an 2>/dev/null | grep ":$FLASK_PORT " | wc -l)
        journaliser "INFO" "Connexions au port $FLASK_PORT: $connexions"
    fi
    
    journaliser "INFO" "=== FIN SNAPSHOT ==="
}

# Fonction pour vérifier la taille du fichier de journalisation
verifier_taille_log() {
    journaliser "DEBUG" "Vérification de la taille du fichier de log..."
    
    if [[ ! -f "$LOG_FILE" ]]; then
        journaliser "WARN" "Fichier de log non trouvé: $LOG_FILE"
        return 1
    fi
    
    local taille_actuelle=$(stat -f%z "$LOG_FILE" 2>/dev/null || stat -c%s "$LOG_FILE" 2>/dev/null || du -b "$LOG_FILE" | cut -f1)
    
    if [[ -z "$taille_actuelle" ]]; then
        journaliser "ERROR" "Impossible de déterminer la taille du fichier de log"
        return 1
    fi
    
    journaliser "DEBUG" "Taille actuelle du log: $taille_actuelle octets / $MAX_LOG_SIZE octets"
    
    if [[ $taille_actuelle -ge $MAX_LOG_SIZE ]]; then
        journaliser "WARN" "Taille du fichier de log critique: $taille_actuelle octets (limite: $MAX_LOG_SIZE)"
        return 0  # Retourne 0 pour indiquer qu'un backup est nécessaire
    else
        journaliser "DEBUG" "Taille du fichier de log acceptable: $taille_actuelle octets"
        return 1  # Retourne 1 pour indiquer qu'aucun backup n'est nécessaire
    fi
}

# Fonction pour effectuer un backup du fichier de journalisation
effectuer_backup_log() {
    journaliser "INFO" "Début de la procédure de backup..."
    
    # Créer le répertoire de backups si nécessaire
    mkdir -p "$BACKUP_DIR"
    
    if [[ ! -d "$BACKUP_DIR" ]]; then
        journaliser "ERROR" "Impossible de créer le répertoire de backup: $BACKUP_DIR"
        return 1
    fi
    
    local timestamp_backup=$(date '+%Y%m%d_%H%M%S')
    local backup_file="$BACKUP_DIR/flask_monitor_${timestamp_backup}.log"
    
    journaliser "INFO" "Création du backup: $backup_file"
    
    # Copier le fichier de log
    if cp "$LOG_FILE" "$backup_file"; then
        journaliser "INFO" "Backup créé avec succès: $backup_file"
        
        # Vérifier la taille du backup
        local taille_backup=$(stat -f%z "$backup_file" 2>/dev/null || stat -c%s "$backup_file" 2>/dev/null || du -b "$backup_file" | cut -f1)
        journaliser "INFO" "Taille du backup: $taille_backup octets"
        
        # Vider le fichier de log original
        if : > "$LOG_FILE"; then
            journaliser "INFO" "Fichier de log original vidé avec succès"
            
            # Réécrire l'entête dans le nouveau log
            journaliser "INFO" "=== NOUVEAU FICHIER DE LOG APRÈS BACKUP ==="
            journaliser "INFO" "Ancien log sauvegardé dans: $backup_file"
            
            # Nettoyer les vieux backups (garder seulement les 10 derniers)
            nettoyer_vieux_backups
            
            return 0
        else
            journaliser "ERROR" "Erreur lors du vidage du fichier de log original"
            return 1
        fi
    else
        journaliser "ERROR" "Erreur lors de la création du backup"
        return 1
    fi
}

# Fonction pour nettoyer les vieux backups
nettoyer_vieux_backups() {
    journaliser "DEBUG" "Nettoyage des vieux backups..."
    
    if [[ ! -d "$BACKUP_DIR" ]]; then
        return 0
    fi
    
    # Compter le nombre total de backups
    local total_backups=$(find "$BACKUP_DIR" -name "flask_monitor_*.log" | wc -l)
    
    if [[ $total_backups -gt 10 ]]; then
        journaliser "INFO" "Nettoyage des backups: $total_backups trouvés (limite: 10)"
        
        # Supprimer les backups les plus anciens
        find "$BACKUP_DIR" -name "flask_monitor_*.log" -type f | sort | head -n $((total_backups - 10)) | while read -r old_backup; do
            journaliser "INFO" "Suppression du vieux backup: $old_backup"
            rm -f "$old_backup"
        done
    else
        journaliser "DEBUG" "Nombre de backups acceptable: $total_backups/10"
    fi
}

# Fonction pour afficher les statistiques
afficher_statistiques() {
    journaliser "DEBUG" "Génération des statistiques..."
    
    if [[ ! -f "$LOG_FILE" ]]; then
        journaliser "WARN" "Fichier de log non disponible pour les statistiques"
        return
    fi
    
    local date_actuelle=$(date '+%Y-%m-%d')
    local total_lignes=$(wc -l < "$LOG_FILE" 2>/dev/null || echo "0")
    local erreurs_aujourdhui=$(grep -c "\[ERROR\].*$date_actuelle" "$LOG_FILE" 2>/dev/null || echo "0")
    local warnings_aujourdhui=$(grep -c "\[WARN\].*$date_actuelle" "$LOG_FILE" 2>/dev/null || echo "0")
    
    journaliser "INFO" "=== STATISTIQUES ==="
    journaliser "INFO" "Lignes dans le log: $total_lignes"
    journaliser "INFO" "Erreurs aujourd'hui: $erreurs_aujourdhui"
    journaliser "INFO" "Avertissements aujourd'hui: $warnings_aujourdhui"
    journaliser "INFO" "Backups existants: $(find "$BACKUP_DIR" -name "*.log" 2>/dev/null | wc -l)"
}

# Fonction principale
main() {
    journaliser "INFO" "=== DÉBUT SURVEILLANCE FLASK ==="
    
    # Vérifier l'état de Flask
    if verifier_flask; then
        local statut_flask=0
    else
        local statut_flask=1
    fi
    
    # Journaliser le statut
    journaliser_statut $statut_flask
    
    # Vérifier la taille du log et effectuer un backup si nécessaire
    if verifier_taille_log; then
        journaliser "WARN" "Taille limite atteinte, backup nécessaire"
        if effectuer_backup_log; then
            journaliser "INFO" "Backup effectué avec succès"
        else
            journaliser "ERROR" "Échec du backup"
        fi
    fi
    
    # Afficher les statistiques
    afficher_statistiques
    
    journaliser "INFO" "=== FIN SURVEILLANCE FLASK ==="
    echo  # Ligne vide pour séparer les exécutions dans les logs
}

# Gestion des signaux pour un arrêt propre
trap 'journaliser "WARN" "Script interrompu par l utilisateur"; exit 1' INT TERM

# Point d'entrée du script
if [[ "${BASH_SOURCE[0]}" == "${0}" ]]; then
    main "$@"
fi