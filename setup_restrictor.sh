#!/bin/bash

# Script d'installation du restricteur d'accès

echo "🔧 Installation du système de restriction d'accès..."

# Vérifier les privilèges
if [[ $EUID -eq 0 ]]; then
    echo "✅ Exécution en tant que root"
else
    echo "⚠️  Exécution en tant qu'utilisateur normal - certaines fonctionnalités peuvent être limitées"
fi

# Copier le script
SCRIPT_SRC="access_restrictor.sh"
SCRIPT_DEST="/usr/local/bin/access_restrictor.sh"

if [[ -f "$SCRIPT_SRC" ]]; then
    cp "$SCRIPT_SRC" "$SCRIPT_DEST"
    chmod +x "$SCRIPT_DEST"
    echo "✅ Script copié vers: $SCRIPT_DEST"
else
    echo "❌ Fichier source $SCRIPT_SRC non trouvé"
    exit 1
fi

# Créer le fichier de log
LOG_DIR="/var/log"
LOG_FILE="$LOG_DIR/access_restrictor.log"

if [[ ! -f "$LOG_FILE" ]]; then
    touch "$LOG_FILE"
    chmod 644 "$LOG_FILE"
    echo "✅ Fichier de log créé: $LOG_FILE"
fi

# Configurer le cron job
CRON_JOB="*/5 * * * * /usr/local/bin/access_restrictor.sh"

# Vérifier si le cron job existe déjà
if crontab -l 2>/dev/null | grep -q "access_restrictor.sh"; then
    echo "ℹ️  Cron job déjà configuré"
else
    (crontab -l 2>/dev/null; echo "$CRON_JOB") | crontab -
    echo "✅ Cron job ajouté: exécution toutes les 5 minutes"
fi

# Afficher la configuration
echo ""
echo "📋 CONFIGURATION INSTALLÉE:"
echo "   Script: $SCRIPT_DEST"
echo "   Logs: $LOG_FILE"
echo "   Cron: Toutes les 5 minutes"
echo "   Restriction: 12h-15h"
echo "   Utilisateur autorisé: Jonathan"
echo ""
echo "🔍 Pour vérifier le cron job: crontab -l"
echo "📊 Pour voir les logs: tail -f $LOG_FILE"
echo "🛑 Pour désinstaller: crontab -e et supprimer la ligne correspondante"

# Test initial
echo ""
echo "🧪 Test initial du script..."
/usr/local/bin/access_restrictor.sh

echo ""
echo "✅ Installation terminée!"