#!/bin/bash

# Charger la configuration
source monitor_config12.sh

# Fonction pour obtenir l'IP du serveur
get_server_ip() {
    hostname -I | awk '{print $1}'
}

SERVER_IP=$(get_server_ip)

echo "🔄 Démarrage du monitoring permanent..."
echo "📡 IP du serveur: $SERVER_IP"
echo "👀 Surveillance de la base de données: $DB_PATH"

# Variable pour suivre la dernière connexion
last_login=""

while true; do
    # Récupérer la dernière connexion
    current_login=$(sqlite3 "$DB_PATH" "SELECT last_login FROM user WHERE last_login IS NOT NULL ORDER BY last_login DESC LIMIT 1;")
    
    # Vérifier si une nouvelle connexion a eu lieu
    if [[ "$current_login" != "$last_login" ]] && [[ -n "$current_login" ]]; then
        echo "🎯 Nouvelle connexion détectée: $current_login"
        
        # Récupérer les données de l'utilisateur
        data=$(sqlite3 "$DB_PATH" "SELECT username, email, last_login, login_count, created_at FROM user WHERE last_login='$current_login' LIMIT 1;")
        
        IFS='|' read -r username email last_login_value login_count created_at <<< "$data"
        
        # Récupérer l'IP du client
        client_ip=$(curl -s ifconfig.me || echo "IP_non_disponible")
        
        # Générer le CSV
        csv_file="users_$(date +%Y%m%d_%H%M%S).csv"
        sqlite3 -header -csv "$DB_PATH" "SELECT username, email, last_login, login_count FROM user;" > "$csv_file"
        
        # Envoyer l'email
        python3 -c "
import smtplib
from email.mime.multipart import MIMEMultipart
from email.mime.text import MIMEText
from email.mime.base import MIMEBase
from email import encoders

# Configuration
smtp_server = 'smtp.gmail.com'
smtp_port = 587
smtp_username = '$SMTP_USER'
smtp_password = '$SMTP_PASS'

# Données
username = '$username'
email = '$email'
last_login = '$last_login_value'
login_count = '$login_count'
created_at = '$created_at'
client_ip = '$client_ip'
server_ip = '$SERVER_IP'

# Création du message
msg = MIMEMultipart()
msg['Subject'] = f'🔔 Nouvelle connexion: {username}'
msg['From'] = smtp_username
msg['To'] = '$EMAIL_TO'

# Contenu HTML
html = f'''
<html>
<body style=\"font-family: Arial, sans-serif;\">
    <div style=\"background: #2c3e50; color: white; padding: 20px; text-align: center;\">
        <h1>🚀 Flask Auth App</h1>
        <p>Nouvelle connexion détectée</p>
    </div>
    <div style=\"padding: 20px;\">
        <h2>👤 Informations de l'utilisateur</h2>
        <table style=\"width: 100%; border-collapse: collapse;\">
            <tr><td style=\"padding: 8px; border-bottom: 1px solid #ddd;\"><strong>Nom d'utilisateur:</strong></td><td style=\"padding: 8px; border-bottom: 1px solid #ddd;\">{username}</td></tr>
            <tr><td style=\"padding: 8px; border-bottom: 1px solid #ddd;\"><strong>Email:</strong></td><td style=\"padding: 8px; border-bottom: 1px solid #ddd;\">{email}</td></tr>
            <tr><td style=\"padding: 8px; border-bottom: 1px solid #ddd;\"><strong>IP du client:</strong></td><td style=\"padding: 8px; border-bottom: 1px solid #ddd;\">{client_ip}</td></tr>
            <tr><td style=\"padding: 8px; border-bottom: 1px solid #ddd;\"><strong>IP du serveur:</strong></td><td style=\"padding: 8px; border-bottom: 1px solid #ddd;\">{server_ip}</td></tr>
            <tr><td style=\"padding: 8px; border-bottom: 1px solid #ddd;\"><strong>Dernière connexion:</strong></td><td style=\"padding: 8px; border-bottom: 1px solid #ddd;\">{last_login}</td></tr>
            <tr><td style=\"padding: 8px; border-bottom: 1px solid #ddd;\"><strong>Nombre de connexions:</strong></td><td style=\"padding: 8px; border-bottom: 1px solid #ddd;\">{login_count}</td></tr>
            <tr><td style=\"padding: 8px; border-bottom: 1px solid #ddd;\"><strong>Compte créé le:</strong></td><td style=\"padding: 8px; border-bottom: 1px solid #ddd;\">{created_at}</td></tr>
        </table>
        <p style=\"margin-top: 20px;\">📎 Un fichier CSV avec la liste des utilisateurs est joint à cet email.</p>
    </div>
</body>
</html>
'''

msg.attach(MIMEText(html, 'html'))

# Ajouter le fichier CSV
with open('$csv_file', 'rb') as f:
    part = MIMEBase('application', 'octet-stream')
    part.set_payload(f.read())
    encoders.encode_base64(part)
    part.add_header('Content-Disposition', f'attachment; filename=\"$csv_file\"')
    msg.attach(part)

# Envoyer l'email
try:
    with smtplib.SMTP(smtp_server, smtp_port) as server:
        server.starttls()
        server.login(smtp_username, smtp_password)
        server.send_message(msg)
    print('✅ Email envoyé avec succès')
except Exception as e:
    print(f'❌ Erreur: {e}')
"
        
        # Nettoyer le fichier CSV
        rm -f "$csv_file"
        
        # Mettre à jour la dernière connexion
        last_login="$current_login"
    fi
    
    # Attendre 5 secondes avant de vérifier à nouveau
    sleep 5
done