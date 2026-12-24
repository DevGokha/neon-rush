"""Account checks with an isolated database and two browser sessions."""
import json
import os
import secrets
import tempfile
import threading
import unittest
from http.client import HTTPConnection
from contextlib import closing


class Accounts(unittest.TestCase):
    def test_sync(self):
        with tempfile.TemporaryDirectory() as folder:
            os.environ['RUSH_DATA'] = folder
            import server
            with server.ThreadingHTTPServer(('127.0.0.1',0),server.Handler) as app:
                thread = threading.Thread(target=app.serve_forever,daemon=True)
                thread.start()
                try:
                    self.exercise(app.server_port)
                finally:
                    app.shutdown()
                    thread.join()

    def exercise(self, port):
        def post(action,body,cookie='',status=200):
            with closing(HTTPConnection('127.0.0.1', port, timeout=10)) as conn:
                conn.request('POST','/api/'+action,json.dumps(body),{
                    'Content-Type':'application/json','Cookie':cookie,'X-Rush':'1'})
                response=conn.getresponse()
                self.assertEqual(response.status,status)
                return json.load(response),response.getheader('Set-Cookie','').split(';')[0]
        creds = dict(name='driver',password=secrets.token_hex(18))
        data = dict(best=90,wallet=1,owned=1,paint=0,xp=0,day=0,daily=0,awards=0,runs=0)
        _,one = post('register',dict(**creds,data=data))
        _,two = post('login',creds)
        self.assertNotEqual(one,two)
        data.update(xp=715,wallet=4,best=1100)
        update = dict(name='driver',version=0,data=data)
        post('save',update,one)
        self.assertEqual(post('profile',{},two)[0]['data'],data)
        post('save',update,two,409)
        post('logout',{},two)
        self.assertIsNone(post('profile',{},two)[0])
        self.assertEqual(post('profile',{},one)[0]['version'],1)


if __name__=='__main__':
    unittest.main()
