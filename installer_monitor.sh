#!/bin/bash

# Script d'installation du monitor Flask

echo "🔧 Installation du système de surveillance Flask..."

# Vérifier les dépendances
check_dependencies() {
    local deps=("pgrep" "date" "mkdir" "cp" "rm")
    for dep in "${deps[@]}"; do
        if ! command -v "$dep" &> /dev/null; then
            echo "❌ Erreur: $dep n'est pas installé"
            exit 1
        fi
    done
    echo "✅ Toutes les dépendances sont satisfaites"
}

# Configurer le cron job
setup_cron() {
    local script_path=$(pwd)/flask_monitor.sh
    
    # Rendre le script exécutable
    chmod +x "$script_path"
    
    # Vérifier si le cron job existe déjà
    if crontab -l 2>/dev/null | grep -q "$script_path"; then
        echo "✅ Cron job déjà configuré"
    else
        # Ajouter la tâche cron (toutes les minutes)
        (crontab -l 2>/dev/null; echo "* * * * * $script_path >> /dev/null 2>&1") | crontab -
        echo "✅ Cron job configuré pour s'exécuter toutes les minutes"
    fi
}

# Créer la structure de répertoires
create_directories() {
    mkdir -p backups
    echo "✅ Répertoire de backups créé"
}

# Tester le script
test_script() {
    echo "🧪 Test du script de surveillance..."
    ./flask_monitor.sh
    echo "✅ Test terminé - Vérifiez le fichier flask_monitor.log"
}

# Afficher les instructions
show_instructions() {
    echo ""
    echo "📋 INSTRUCTIONS DE CONFIGURATION:"
    echo "1. Le script s'exécutera toutes les minutes via cron"
    echo "2. Les logs sont sauvegardés dans: $(pwd)/flask_monitor.log"
    echo "3. Les backups sont stockés dans: $(pwd)/backups/"
    echo "4. Taille maximale des logs: 2 Mo"
    echo ""
    echo "🔍 POUR VÉRIFIER:"
    echo "   crontab -l                  # Voir les tâches cron"
    echo "   tail -f flask_monitor.log   # Surveiller les logs en temps réel"
    echo "   ls -la backups/             # Voir les backups"
    echo ""
    echo "🛠️  POUR MODIFIER:"
    echo "   crontab -e                  # Éditer les tâches cron"
    echo "   nano flask_monitor.sh       # Modifier la configuration"
}

main() {
    echo "🔍 Vérification des dépendances..."
    check_dependencies
    
    echo "📁 Création de la structure..."
    create_directories
    
    echo "⏰ Configuration du cron job..."
    setup_cron
    
    echo "🧪 Test du script..."
    test_script
    
    show_instructions
    
    echo ""
    echo "🎉 Installation terminée avec succès!"
}

main