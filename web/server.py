"""Private preview service. Serve only exported files, never the save directory."""
import hashlib, hmac, json, os, re, secrets, sqlite3, threading, time
from contextlib import closing
from http.cookies import SimpleCookie
from http.server import ThreadingHTTPServer, SimpleHTTPRequestHandler
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
PRIVATE = Path(os.getenv("RUSH_DATA", ROOT / ".private"))
PRIVATE.mkdir(mode=0o700, parents=True, exist_ok=True)
DB = PRIVATE / "profiles.sqlite"
with closing(sqlite3.connect(DB)) as db:
    db.executescript("""
        CREATE TABLE IF NOT EXISTS drivers(
          name TEXT PRIMARY KEY, salt BLOB, digest BLOB, data TEXT, version INTEGER DEFAULT 0);
        CREATE TABLE IF NOT EXISTS sessions(
          id TEXT PRIMARY KEY, name TEXT, expires INTEGER);
    """)

lock = threading.Lock()
attempts = []
def digest(password, salt):
    return hashlib.scrypt(password.encode(), salt=salt, n=2**15, r=8, p=3, maxmem=64<<20)

def valid(data):
    fields = {'best','wallet','paint','owned','xp','day','daily','awards','runs'}
    return (isinstance(data,dict) and set(data)==fields and
            all(type(v) is int and 0<=v<2**53 for v in data.values()) and
            data['paint']<4 and data['owned']<16 and data['owned'] & (1<<data['paint']))

class Handler(SimpleHTTPRequestHandler):
    def __init__(self,*args,**kwargs):
        super().__init__(*args,directory=str(ROOT/'build'),**kwargs)

    def end_headers(self):
        self.send_header('Cache-Control','no-store' if self.path.startswith('/api/') else 'no-cache')
        self.send_header('X-Content-Type-Options','nosniff')
        super().end_headers()

    def reply(self,status,obj,cookie=None):
        data = json.dumps(obj).encode()
        self.send_response(status)
        if cookie is not None:
            secure = '' if self.headers.get('Host','').split(':')[0] in ('localhost','127.0.0.1') else '; Secure'
            self.send_header('Set-Cookie',f'nr_session={cookie}; HttpOnly; SameSite=Lax; Path=/; Max-Age={2592000 if cookie else 0}{secure}')
        self.send_header('Content-Type','application/json')
        self.send_header('Content-Length',str(len(data)))
        self.end_headers()
        self.wfile.write(data)

    def do_POST(self):
        if self.headers.get('X-Rush')!='1' or self.headers.get_content_type()!='application/json':
            return self.reply(403,'Request denied')
        try:
            length = int(self.headers.get('Content-Length',0))
            if not 0<length<=4096:
                raise ValueError
            req = json.loads(self.rfile.read(length))
            if not isinstance(req,dict):
                raise ValueError
        except (ValueError,RecursionError):
            return self.reply(400,'Invalid request')
        cookies = SimpleCookie(self.headers.get('Cookie',''))
        token = cookies['nr_session'].value if 'nr_session' in cookies else ''
        key = hashlib.sha256(token.encode()).digest()
        with closing(sqlite3.connect(DB)) as db, db:
            now = int(time.time())
            if self.path in ('/api/register','/api/login'):
                name, password = req.get('name'),req.get('password')
                if not isinstance(name,str) or not re.fullmatch('[A-Za-z0-9_]{3,24}',name) or not isinstance(password,str) or not 12<=len(password)<=128:
                    return self.reply(400,'Use 3–24 letters, numbers or underscores and a 12–128 character password.')
                name = name.lower()
                with lock:
                    attempts[:] = [t for t in attempts if t>now-60]
                    if len(attempts)>=15:
                        return self.reply(429,'Wait one minute before trying again.')
                    attempts.append(now)
                    row = db.execute('SELECT salt,digest FROM drivers WHERE name=?',(name,)).fetchone()
                    salt = row[0] if row else secrets.token_bytes(16)
                    hashed = digest(password,salt)
                    if self.path.endswith('register'):
                        if row or not valid(req.get('data')):
                            return self.reply(409,'Choose a different driver name.')
                        db.execute('INSERT INTO drivers VALUES(?,?,?,?,0)',(name,salt,hashed,json.dumps(req['data'])))
                    elif not row or not hmac.compare_digest(hashed,row[1]):
                        return self.reply(401,'Check your driver name and password.')
                token = secrets.token_urlsafe(32)
                db.execute('DELETE FROM sessions WHERE id=? OR expires<?',(key,now))
                db.execute('INSERT INTO sessions VALUES(?,?,?)',(hashlib.sha256(token.encode()).digest(),name,now+2592000))
                db.commit()
                return self.reply(200,True,token)
            if self.path=='/api/logout':
                db.execute('DELETE FROM sessions WHERE id=?',(key,))
                db.commit()
                return self.reply(200,True,'')
            row = db.execute('SELECT name,data,version FROM drivers JOIN sessions USING(name) WHERE id=? AND expires>?',(key,now)).fetchone()
            if self.path=='/api/profile':
                return self.reply(200,dict(name=row[0],data=json.loads(row[1]),version=row[2]) if row else None)
            if not row or req.get('name')!=row[0]:
                return self.reply(401,'Session changed. Sign in again.')
            if self.path!='/api/save' or not valid(req.get('data')) or type(req.get('version')) is not int:
                return self.reply(400,'Invalid save')
            updated = db.execute('UPDATE drivers SET data=?,version=version+1 WHERE name=? AND version=?',
                                 (json.dumps(req['data']),row[0],req['version']))
            if not updated.rowcount:
                return self.reply(409,'Newer save on another device. Reload to use it.')
            db.commit()
            self.reply(200,row[2]+1)

if __name__=='__main__':
    ThreadingHTTPServer(('0.0.0.0',int(os.getenv('PORT','3000'))),Handler).serve_forever()
