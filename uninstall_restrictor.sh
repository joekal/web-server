#!/bin/bash

echo "🗑️  Désinstallation du système de restriction d'accès..."

# Supprimer le cron job
if crontab -l 2>/dev/null | grep -q "access_restrictor.sh"; then
    crontab -l | grep -v "access_restrictor.sh" | crontab -
    echo "✅ Cron job supprimé"
else
    echo "ℹ️  Aucun cron job trouvé"
fi

# Supprimer le script
SCRIPT_DEST="/usr/local/bin/access_restrictor.sh"
if [[ -f "$SCRIPT_DEST" ]]; then
    rm -f "$SCRIPT_DEST"
    echo "✅ Script supprimé: $SCRIPT_DEST"
fi

# Optionnel: Supprimer les logs
LOG_FILE="/var/log/access_restrictor.log"
if [[ -f "$LOG_FILE" ]]; then
    echo "📁 Le fichier de log $LOG_FILE n'a pas été supprimé (conservation des historiques)"
    echo "💡 Pour supprimer manuellement: rm $LOG_FILE"
fi

echo "✅ Désinstallation terminée!"