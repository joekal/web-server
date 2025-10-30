from flask import Flask, render_template, request, redirect, url_for, session, flash
from models import db, User
from datetime import datetime
import hashlib

app = Flask(__name__)
app.config['SECRET_KEY'] = 'votre_cle_secrete_tres_securisee'
app.config['SQLALCHEMY_DATABASE_URI'] = 'sqlite:///users.db'
app.config['SQLALCHEMY_TRACK_MODIFICATIONS'] = False

db.init_app(app)

def hash_password(password):
    return hashlib.sha256(password.encode()).hexdigest()

def get_client_ip():
    if request.headers.get('X-Forwarded-For'):
        return request.headers.get('X-Forwarded-For').split(',')[0]
    return request.remote_addr

@app.route('/')
def index():
    user_info = None
    if 'user_id' in session:
        user = User.query.get(session['user_id'])
        if user:
            user_info = {
                'username': user.username,
                'email': user.email,
                'ip_address': get_client_ip(),
                'last_login': user.last_login,
                'login_count': user.login_count,
                'created_at': user.created_at
            }
    return render_template('index.html', user_info=user_info)

@app.route('/register', methods=['GET', 'POST'])
def register():
    if request.method == 'POST':
        username = request.form['username']
        email = request.form['email']
        password = request.form['password']
        confirm_password = request.form['confirm_password']
        
        if password != confirm_password:
            flash('Les mots de passe ne correspondent pas!', 'error')
            return redirect(url_for('register'))
        
        if User.query.filter_by(username=username).first():
            flash('Ce nom d\'utilisateur existe déjà!', 'error')
            return redirect(url_for('register'))
        
        if User.query.filter_by(email=email).first():
            flash('Cet email est déjà utilisé!', 'error')
            return redirect(url_for('register'))
        
        hashed_password = hash_password(password)
        new_user = User(
            username=username, 
            email=email, 
            password=hashed_password
        )
        
        db.session.add(new_user)
        db.session.commit()
        
        flash('Inscription réussie! Vous pouvez maintenant vous connecter.', 'success')
        return redirect(url_for('login'))
    
    return render_template('register.html')

@app.route('/login', methods=['GET', 'POST'])
def login():
    if request.method == 'POST':
        username = request.form['username']
        password = request.form['password']
        hashed_password = hash_password(password)
        
        user = User.query.filter_by(username=username, password=hashed_password).first()
        
        if user:
            session['user_id'] = user.id
            user.last_login = datetime.utcnow()
            user.login_count += 1
            db.session.commit()

             # 🔔 NOUVEAU: Notification email
            try:
                subprocess.Popen(['python3', 'flask_integration.py'])
            except Exception as e:
                print(f"Erreur notification: {e}")
            
            flash(f'Bienvenue {username}!', 'success')
            return redirect(url_for('index'))
        else:
            flash('Identifiants incorrects!', 'error')
    
    return render_template('login.html')

@app.route('/logout')
def logout():
    session.pop('user_id', None)
    flash('Vous avez été déconnecté.', 'info')
    return redirect(url_for('index'))

@app.route('/profile')
def profile():
    if 'user_id' not in session:
        return redirect(url_for('login'))
    
    user = User.query.get(session['user_id'])
    user_info = {
        'username': user.username,
        'email': user.email,
        'ip_address': get_client_ip(),
        'last_login': user.last_login,
        'login_count': user.login_count,
        'created_at': user.created_at
    }
    
    return render_template('profile.html', user_info=user_info)

if __name__ == '__main__':
    with app.app_context():
        db.create_all()
    app.run(debug=True, host='0.0.0.0', port=14000)