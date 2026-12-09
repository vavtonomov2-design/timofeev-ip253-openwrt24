
#!/bin/sh
set -e

chmod +x ./ip253_tunnel

service ip253-tunnel-minsk restart
service ip253-tunnel-netherlands restart
