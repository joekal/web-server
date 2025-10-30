#!/bin/bash

echo "🔧 Installation des services de monitoring..."

# Rendre tous les scripts exécutables
chmod +x *.sh

# Créer les répertoires nécessaires
mkdir -p logs
mkdir -p backups

# Vérifier les dépendances
echo "📦 Vérification des dépendances..."

if ! command -v python3 > /dev/null; then
    echo "❌ Python3 n'est pas installé"
    exit 1
fi

if ! command -v curl > /dev/null; then
    echo "❌ curl n'est pas installé"
    exit 1
fi

# Vérifier les terminaux disponibles
echo "🔍 Vérification des terminaux..."
if command -v gnome-terminal > /dev/null; then
    echo "✅ GNOME Terminal disponible"
elif command -v xterm > /dev/null; then
    echo "✅ xterm disponible"
elif command -v konsole > /dev/null; then
    echo "✅ Konsole disponible"
else
    echo "⚠️  Aucun terminal graphique trouvé, le serveur démarrera en arrière-plan"
fi

echo ""
echo "✅ Installation terminée!"
echo ""
echo "📋 Commandes disponibles:"
echo "   ./manage_all_services.sh start    - Démarrer tous les services"
echo "   ./manage_all_services.sh stop     - Arrêter tous les services"
echo "   ./manage_all_services.sh status   - Vérifier l'état"
echo "   ./server_watchdog.sh             - Démarrer seulement le watchdog"
echo ""
echo "🔧 Configuration:"
echo "   Modifiez services_config.sh pour personnaliser les paramètres"