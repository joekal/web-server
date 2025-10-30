#!/bin/bash

# Script de monitoring des restrictions

LOG_FILE="/var/log/access_restrictor.log"

echo "🔍 Monitoring des restrictions d'accès"
echo "======================================"

# Vérifier si le fichier de log existe
if [[ ! -f "$LOG_FILE" ]]; then
    echo "❌ Fichier de log non trouvé: $LOG_FILE"
    exit 1
fi

# Afficher les dernières entrées
echo ""
echo "📊 Dernières activités:"
tail -20 "$LOG_FILE"

# Vérifier le statut du cron job
echo ""
echo "⏰ Statut du cron job:"
if crontab -l 2>/dev/null | grep -q "access_restrictor.sh"; then
    echo "✅ Cron job actif"
    crontab -l | grep "access_restrictor.sh"
else
    echo "❌ Cron job non trouvé"
fi

# Vérifier l'heure actuelle et les restrictions
echo ""
echo "🎯 Statut actuel:"
current_hour=$(date +%H)
current_user=$(whoami)

echo "   Heure: ${current_hour}h"
echo "   Utilisateur: $current_user"

if [[ $current_hour -ge 12 && $current_hour -lt 15 ]]; then
    if [[ "$current_user" == "Jonathan" ]]; then
        echo "   🔓 Accès: AUTORISÉ (utilisateur privilégié)"
    else
        echo "   🔒 Accès: RESTREINT (période de restriction)"
    fi
else
    echo "   🔓 Accès: LIBRE (hors période de restriction)"
fi

# Vérifier si le serveur web tourne
echo ""
echo "🚀 Statut du serveur web:"
if pgrep -f "python.*app.py" > /dev/null || pgrep -f "flask" > /dev/null; then
    echo "   ✅ Serveur web en cours d'exécution"
    pgrep -f "python.*app.py" | while read pid; do
        echo "   PID: $pid"
    done
else
    echo "   ❌ Serveur web arrêté"
fi