# server.py

import asyncio
import matlab.engine
from aioquic.asyncio import serve
from aioquic.quic.configuration import QuicConfiguration
from aioquic.quic.events import HandshakeCompleted
from aioquic.asyncio.protocol import QuicConnectionProtocol
from aioquic.h3.connection import H3Connection, H3_ALPN
from aioquic.h3.events import HeadersReceived

eng = None
encrypted_data = b''

class H3ServerProtocol(QuicConnectionProtocol):
    def __init__(self, *args, **kwargs):
        super().__init__(*args, **kwargs)
        self._h3 = None

    def quic_event_received(self, event):
        if isinstance(event, HandshakeCompleted):
            if event.alpn_protocol == "h3":
                self._h3 = H3Connection(self._quic)
            else:
                self._quic.close()
            return

        if not self._h3:
            return

        for h3_event in self._h3.handle_event(event):
            if isinstance(h3_event, HeadersReceived):
                # Şifreli baytları gönder
                self._h3.send_headers(
                    stream_id=h3_event.stream_id,
                    headers=[
                        (b":status", b"200"),
                        (b"content-type", b"application/octet-stream"),
                    ],
                    end_stream=False
                )
                self._h3.send_data(
                    stream_id=h3_event.stream_id,
                    data=encrypted_data,
                    end_stream=True
                )
                self.transmit()

async def main():
    global eng, encrypted_data

    # 1) MATLAB Engine ve encryption.m
    print("MATLAB engine başlatılıyor (Server)…")
    eng = matlab.engine.start_matlab()
    eng.cd(r".", nargout=0)
    print("encryption.m çalıştırılıyor…")
    eng.eval("encryption", nargout=0)

    # 2) Şifreli görüntüyü dosyaya kaydet
    print("Şifreli görüntü kaydediliyor: encrypted_image.png")
    eng.eval("imwrite(uint8(encrypted_image2), 'encrypted_image.png')", nargout=0)

    # 3) Diskten oku
    with open("encrypted_image.png", "rb") as f:
        encrypted_data = f.read()
    print(f"Şifreli veri boyutu: {len(encrypted_data)} bayt")

    # 4) QUIC/HTTP3 konfigürasyonu
    config = QuicConfiguration(is_client=False, alpn_protocols=H3_ALPN)
    config.load_cert_chain("cert.pem", "key.pem")

    # 5) Server’ı başlat
    print("Server dinlemede: 0.0.0.0:4433 (HTTP/3)…")
    await serve("0.0.0.0", 4433, configuration=config, create_protocol=H3ServerProtocol)
    await asyncio.Event().wait()

if __name__=="__main__":
    try:
        asyncio.run(main())
    except KeyboardInterrupt:
        if eng:
            eng.quit()
        print("Server kapatıldı.")
