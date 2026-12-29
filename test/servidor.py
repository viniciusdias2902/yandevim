# Uma API do Claude de mentira para os testes: grava o pedido e responde em pedaços.
import http.server, json, sys, time
class H(http.server.BaseHTTPRequestHandler):
    def do_POST(self):
        corpo = json.loads(self.rfile.read(int(self.headers['content-length'])))
        with open(sys.argv[1], 'a') as f: f.write(json.dumps({'chave': self.headers.get('x-api-key'), 'versao': self.headers.get('anthropic-version'), 'corpo': corpo}) + '\n')
        ultima = corpo['messages'][-1]['content']
        if ultima == 'erro':
            self.send_response(401); self.end_headers()
            return self.wfile.write(json.dumps({'type': 'error', 'error': {'type': 'authentication_error', 'message': 'invalid x-api-key'}}).encode())
        self.send_response(200); self.send_header('content-type', 'text/event-stream'); self.end_headers()
        texto = 'Você voltou. "Eu" sabia\\o. Até o coração parou.'
        ev = [{'type': 'message_start', 'message': {}}, {'type': 'content_block_start', 'index': 0, 'content_block': {'type': 'thinking', 'thinking': '', 'signature': ''}},
              {'type': 'content_block_delta', 'index': 0, 'delta': {'type': 'signature_delta', 'signature': 'abc'}},
              {'type': 'content_block_start', 'index': 1, 'content_block': {'type': 'text', 'text': ''}}]
        ev += [{'type': 'content_block_delta', 'index': 1, 'delta': {'type': 'text_delta', 'text': texto[i:i+7]}} for i in range(0, len(texto), 7)]
        ev += [{'type': 'message_delta', 'delta': {'stop_reason': 'end_turn'}, 'usage': {'output_tokens': 9}}, {'type': 'message_stop'}]
        dados = ''.join(f"event: {e['type']}\ndata: {json.dumps(e, ensure_ascii=False)}\n\n" for e in ev).encode()
        for i in range(0, len(dados), 37): self.wfile.write(dados[i:i+37]); self.wfile.flush(); time.sleep(0.002)
    def log_message(self, *a): pass
s = http.server.HTTPServer(('127.0.0.1', 0), H); print(s.server_port, flush=True); s.serve_forever()
