# Setup

Setup notes for Ubuntu and MATLAB R2015b with USRP N210 radios. If `ifconfig` is not found, install the `net-tools` package.

Edit system files with `sudoedit` (or `sudo vi`). Do not make them writable by everyone.

## Hardware setup

<img src="hwsetup.jpg" alt="Hardware setup" width="600" style="max-width: 100%;">

## (A) Ubuntu and USRP N210 setup

### 1) Ethernet settings

**a)** Find the Ethernet interface that is not connected to the internet.

```sh
ifconfig
```

**b)** If it is called `eth1`, give it a static IP address, for example 192.168.10.1 for DTx or 192.168.20.1 for DRx. This change lasts until the next reboot:

```sh
sudo ifconfig eth1 192.168.10.1 netmask 255.255.255.0
ifconfig eth1
```

**c)** To keep the setting after a reboot, edit `/etc/network/interfaces`:

```sh
sudoedit /etc/network/interfaces
```

Append these lines, then log out and log back in:

```text
# USRP configuration
auto eth1
iface eth1 inet static
   address   192.168.10.1
   netmask   255.255.255.0
   network   192.168.10.0
   broadcast 192.168.10.255
```

### 2) Maximum OS send and receive buffer size

**a)** Temporary change:

```sh
sudo sysctl -w net.core.wmem_max=1048576
sudo sysctl -w net.core.rmem_max=50000000
```

**b)** To keep it after a reboot, edit `/etc/sysctl.conf`:

```sh
sudoedit /etc/sysctl.conf
```

Append these lines, then log out and log back in:

```text
net.core.wmem_max=1048576
net.core.rmem_max=50000000
```

### 3) Thread priority

This gives the transmitter and receiver routines a high scheduling priority.

Edit `/etc/security/limits.conf`:

```sh
sudoedit /etc/security/limits.conf
```

Append these lines before `# End of file`, and replace `ram` with your Unix login name:

```text
@usrp  -    rtprio    50
ram    -    rtprio    50
```

## (B) MATLAB R2015b USRP support package

### 1) Where to install

The support package was installed in `/usr/local/MATLAB/R2015b/SupportPackages` on every lab machine. The MEX files store this folder, so it has to be the same on each machine. It also has to be readable by every user who runs the code, which a folder under `/home/<userName>` is not.

### 2) Installation steps

**a)** Run `supportPackageInstaller` in MATLAB. Download the USRP support package `usrpradio_download` to a folder, for example <code>/<wbr>home/<wbr>ram/<wbr>Documents/<wbr>MATLAB/<wbr>SupportPackages/<wbr>R2015b/<wbr>downloads</code>, replacing `ram` with your login name.

**b)** Move `usrpradio_download` to <code>/<wbr>usr/<wbr>local/<wbr>MATLAB/<wbr>R2015b/<wbr>SupportPackages/<wbr>downloads/<wbr></code>.

**c)** In the installer, choose "Install from folder" and install from that folder. You may be asked to log in to your MathWorks account.

**d)** Add the support package folders to the MATLAB path. Use Set Path to add <code>/<wbr>usr/<wbr>local/<wbr>MATLAB/<wbr>R2015b/<wbr>toolbox/<wbr>shared/<wbr>hwconnectinstaller</code>.

### 3) Default MATLAB startup folder (optional)

To start MATLAB in `/usr/local/MATLAB/DTx`:

**a)** Append this line to `~/.profile` and `~/.bashrc`:

```sh
export MATLAB_USE_USERWORK=1
```

**b)** Create the shared folder if it does not exist, and let members of its group write to it:

```sh
sudo mkdir -p /usr/local/MATLAB/DTx
sudo chgrp <group> /usr/local/MATLAB/DTx
sudo chmod 2775 /usr/local/MATLAB/DTx
```

Replace `<group>` with a group that contains the users who run the code.

**c)** In MATLAB, set the startup folder:

```matlab
userpath('/usr/local/MATLAB/DTx');
u = userpath;
cd(u(1:end-1));
```

**d)** Restart the computer, start MATLAB, and check that it starts in the shared folder.

Then build the MEX files and run the scripts as described in [README.md](README.md).
