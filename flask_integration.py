#!/usr/bin/env python3
"""
Script à appeler depuis Flask après une connexion utilisateur
"""

import subprocess
import threading
import os

def send_login_notification():
    """
    Fonction à appeler après une connexion utilisateur réussie
    Déclenche l'envoi d'email en arrière-plan
    """
    def send_email_background():
        try:
            script_dir = os.path.dirname(os.path.abspath(__file__))
            monitor_script = os.path.join(script_dir, "user_monitor_trigger.sh")
            
            if os.path.exists(monitor_script):
                subprocess.run(['bash', monitor_script], timeout=30)
                print("✅ Notification email envoyée")
            else:
                print("❌ Script de monitoring non trouvé")
                
        except Exception as e:
            print(f"❌ Erreur envoi email: {e}")
    
    # Lancer dans un thread séparé pour ne pas bloquer Flask
    thread = threading.Thread(target=send_email_background)
    thread.daemon = True
    thread.start()

if __name__ == "__main__":
    send_login_notification()