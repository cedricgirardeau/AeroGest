# Télécharger Docker CE (remplacez par la version souhaitée)
wget https://download.docker.com/linux/ubuntu/dists/noble/pool/stable/amd64/docker-ce_24.0.7-1~ubuntu.24.04~noble_amd64.deb

# Télécharger Docker CLI
wget https://download.docker.com/linux/ubuntu/dists/noble/pool/stable/amd64/docker-ce-cli_24.0.7-1~ubuntu.24.04~noble_amd64.deb

# Télécharger containerd
wget https://download.docker.com/linux/ubuntu/dists/noble/pool/stable/amd64/containerd.io_1.6.28-1_amd64.deb

# Installer les paquets
sudo dpkg -i docker-ce_*.deb docker-ce-cli_*.deb containerd.io_*.deb

# Télécharger Docker Compose
sudo curl -k -L "https://github.com/docker/compose/releases/latest/download/docker-compose-$(uname -s)-$(uname -m)" -o /usr/local/bin/docker-compose

# Rendre exécutable
sudo chmod +x /usr/local/bin/docker-compose
