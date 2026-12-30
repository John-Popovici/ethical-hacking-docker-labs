FROM kalilinux/kali-rolling
ENV DEBIAN_FRONTEND=noninteractive

# Install common security tools for all labs. Keep this list complete: labs must
# never apt-get / pip-install at container start (slow, breaks offline use).
# No GUI Wireshark here - browser Wireshark lives in its own container image;
# the attacker needs tshark (CLI) only.
RUN apt-get update && \
    apt-get install -y --no-install-recommends \
        nmap \
        hydra \
        medusa \
        john \
        hashcat \
        tshark \
        netcat-traditional \
        telnet \
        openssh-client \
        curl \
        wget \
        git \
        jq \
        iputils-ping \
        python3 \
        python3-pip \
        python3-pwntools \
        gobuster \
        nikto \
        sqlmap \
        dirb \
        wordlists \
        ldap-utils \
        smbclient \
        default-mysql-client \
        snmp \
        enum4linux \
        enum4linux-ng \
        sshpass \
        proxychains4 \
        gdb \
        && rm -rf /var/lib/apt/lists/* && \
    ( gunzip -f /usr/share/wordlists/rockyou.txt.gz || true ) && \
    pip3 install --break-system-packages --no-cache-dir ROPgadget

# pwntools' `asm()` runs `cpp` (C preprocessor) before assembling; the Kali
# base has binutils (as/ld) but not cpp unless gcc/cpp is installed.
RUN apt-get update && \
    apt-get install -y --no-install-recommends cpp && \
    rm -rf /var/lib/apt/lists/*

# `proxychains` is the command the guides use; Kali ships proxychains4.
RUN if [ ! -e /usr/local/bin/proxychains ]; then ln -s /usr/bin/proxychains4 /usr/local/bin/proxychains; fi

# Create hacker user
RUN useradd -m -s /bin/bash hacker && \
    echo 'hacker:hacker' | chpasswd && \
    usermod -aG sudo hacker

# Penetration-testing-workstation feel: a welcome banner + a generic `labhelp`
# command on every INTERACTIVE shell (Kali's own ~/.bashrc already supplies the
# iconic themed prompt, which we keep). Installed for both shell types —
# /etc/profile.d for ssh login shells, /etc/bash.bashrc for the docker-exec
# attacker shell. The snippet is $--guarded so a non-interactive `bash -c` or
# `ssh host cmd` (week 9 tunnels) stays clean, no banner spam.
# exFAT gives copied files mode 0700, so set 644/755 explicitly.
COPY base/motd /etc/motd-eh
COPY base/labhelp /usr/local/bin/labhelp
COPY base/lab-bashrc /etc/profile.d/00-eh-workstation.sh
COPY base/proxychains4.conf /etc/proxychains4.conf
RUN chmod 644 /etc/motd-eh /etc/profile.d/00-eh-workstation.sh /etc/proxychains4.conf \
    && chmod 755 /usr/local/bin/labhelp \
    && cat /etc/profile.d/00-eh-workstation.sh >> /etc/bash.bashrc

USER hacker
WORKDIR /home/hacker
CMD ["/bin/bash"]