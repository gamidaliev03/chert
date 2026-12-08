"""Run a static CHERT export on loopback for local browser play."""
import argparse
from functools import partial
from http.server import SimpleHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path
import threading
import webbrowser


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("directory", type=Path, help="Каталог, внутри которого лежит chert/index.html.")
    parser.add_argument("--port", type=int, default=8768)
    parser.add_argument("--open", action="store_true")
    args = parser.parse_args()
    if not (args.directory / "chert" / "index.html").is_file():
        parser.error("В указанном каталоге нет chert/index.html.")
    handler = partial(SimpleHTTPRequestHandler, directory=str(args.directory))
    try:
        with ThreadingHTTPServer(("127.0.0.1", args.port), handler) as server:
            url = f"http://127.0.0.1:{server.server_port}/chert/"
            print(f"ЧЁРТ открыт на {url}\nОстановка сервера — Control+C.", flush=True)
            if args.open:
                threading.Thread(target=webbrowser.open, args=(url,), daemon=True).start()
            server.serve_forever()
    except OSError as error:
        parser.exit(1, f"Сервер не запустился: {error}. Если игра уже открыта, вернитесь в её вкладку.\n")
    except KeyboardInterrupt:
        pass


if __name__ == "__main__":
    main()
