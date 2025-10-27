use [this]([url](https://github.com/alirezainallo/piper_bash)) server.
and [piper server command]([url](https://github.com/alirezainallo/startUpLinuxTools/blob/master/install.txt)) like:
```bash
pip install piper-tts[http]
python -m piper.download_voices en_US-lessac-medium
python -m piper.http_server -m en_US-joe-medium --port 8082 --data-dir ./output
```
i run it on my [server]([url](http://188.245.184.197:5000/)).
