# client.py

import asyncio
import os
import shutil
import matlab.engine
from aioquic.asyncio import connect
from aioquic.quic.configuration import QuicConfiguration
from aioquic.quic.events import HandshakeCompleted, ConnectionTerminated
from aioquic.asyncio.protocol import QuicConnectionProtocol
from aioquic.h3.connection import H3Connection, H3_ALPN
from aioquic.h3.events import DataReceived

eng = None

class H3ClientProtocol(QuicConnectionProtocol):
    def __init__(self, *args, **kwargs):
        super().__init__(*args, **kwargs)
        self._h3 = None
        self._buf = bytearray()

    def quic_event_received(self, event):
        global eng

        # TLS el sıkışması tamamlandı
        if isinstance(event, HandshakeCompleted) and event.alpn_protocol == "h3":
            self._h3 = H3Connection(self._quic)
            sid = self._quic.get_next_available_stream_id()
            self._h3.send_headers(
                stream_id=sid,
                headers=[
                    (b":method", b"GET"),
                    (b":scheme", b"https"),
                    (b":authority", b"localhost:4433"),
                    (b":path", b"/"),
                ],
                end_stream=True
            )
            self.transmit()
            return

        # HTTP/3 eventleri
        if self._h3:
            for he in self._h3.handle_event(event):
                if isinstance(he, DataReceived):
                    self._buf.extend(he.data)
                    if he.stream_ended:
                        print("MATLAB decryption script’i çalıştırılıyor…", flush=True)

                        # 1) Şifreli veriyi MATLAB’a aktar
                        eng.workspace["encrypted_image2"] = matlab.uint8(self._buf)

                        # 2) Parametreleri yükle (cipher_params.mat zaten script tarafından kullanılıyor)
                        eng.eval("load('cipher_params.mat')", nargout=0)

                        # 3) Decryption fonksiyonunu çalıştır (decryption.m içinde oluşturuluyor)
                        eng.eval("decryption", nargout=0)

                        # 4) MATLAB tarafından hesaplanan görüntüyü diske yaz:
                        #    'image_reconstructed_uint8' matrisini kaydet
                        eng.eval(
                            "imwrite(image_reconstructed_uint8, fullfile(pwd, 'client_decrypted.png'))",
                            nargout=0
                        )

                        print("Client decrypted image saved as client_decrypted.png", flush=True)
                        self._quic.close()
                        return

        if isinstance(event, ConnectionTerminated):
            print(f"ConnectionTerminated: {event.error_code}", flush=True)

async def main():
    global eng

    # MATLAB engine başlat ve çalışma dizinini script klasörüne ayarla
    script_dir = os.path.dirname(__file__)
    print("MATLAB engine başlatılıyor (Client)…", flush=True)
    eng = matlab.engine.start_matlab()
    eng.cd(script_dir, nargout=0)

    # QUIC/HTTP3 konfigürasyonu
    config = QuicConfiguration(is_client=True, alpn_protocols=H3_ALPN)
    config.verify_mode = False

    try:
        async with connect(
            "127.0.0.1", 4433,
            configuration=config,
            create_protocol=H3ClientProtocol
        ) as client:
            await client.wait_closed()
    except Exception as e:
        print("Hata:", e, flush=True)
    finally:
        if eng:
            eng.quit()
            print("MATLAB engine kapatıldı (Client).", flush=True)

if __name__ == "__main__":
    asyncio.run(main())
