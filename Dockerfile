# Copyright (C) 2015-2016 Intel Corporation
#
# This program is free software; you can redistribute it and/or modify
# it under the terms of the GNU General Public License version 2 as
# published by the Free Software Foundation.
#
# This program is distributed in the hope that it will be useful,
# but WITHOUT ANY WARRANTY; without even the implied warranty of
# MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
# GNU General Public License for more details.
#
# You should have received a copy of the GNU General Public License along
# with this program; if not, write to the Free Software Foundation, Inc.,
# 51 Franklin Street, Fifth Floor, Boston, MA 02110-1301 USA.

# Since this Dockerfile is used in multiple images, force the builder to
# specify the BASE_DISTRO. This should hopefully prevent accidentally using
# a default, when another distro was desired.
ARG BASE_DISTRO=SPECIFY_ME

FROM reliableembeddedsystems/yocto:$BASE_DISTRO-base

USER root

ADD https://raw.githubusercontent.com/crops/extsdk-container/master/restrict_useradd.sh  \
        https://raw.githubusercontent.com/crops/extsdk-container/master/restrict_groupadd.sh \
        https://raw.githubusercontent.com/crops/extsdk-container/master/usersetup.py \
        /usr/bin/
COPY distro-entry.sh poky-entry.py poky-launch.sh /usr/bin/
COPY sudoers.usersetup /etc/

# For ubuntu, do not use dash.
RUN which dash &> /dev/null && (\
    echo "dash dash/sh boolean false" | debconf-set-selections && \
    DEBIAN_FRONTEND=noninteractive dpkg-reconfigure dash) || \
    echo "Skipping dash reconfigure (not applicable)"

# --> rber

# extra config files rber wants in sdk container
COPY etc/skel/gitconfig /etc/skel/.gitconfig

# /etc/skel/.vim/
# ├── ftdetect
# │   └── bitbake.vim
# ├── ftplugin
# │   └── bitbake.vim
# ├── indent
# │   └── bitbake.vim
# ├── plugin
# │   ├── newbbappend.vim
# │   └── newbb.vim
# └── syntax
#     └── bitbake.vim

COPY etc/skel/vim/.          /etc/skel/.vim/

# key which is known to gitpod
COPY etc/skel/ssh/.          /etc/skel/.ssh/

# get updates
RUN apt-get update -y
RUN apt-get upgrade -y

# additional needed packages
RUN apt-get -y install libncursesw5-dev

# <-- rber

# --> packages to create yocto docs
#RUN apt-get -y install make python3-pip
#RUN pip3 install --upgrade pip setuptools wheel
#RUN pip3 install sphinx sphinx_rtd_theme pyyaml
# <-- packages to create yocto docs

# --> packages to create yocto docs
RUN apt-get -y install --no-install-recommends \
    make \
    python3-sphinx \
    python3-sphinx-rtd-theme \
    python3-yaml
# <-- packages to create yocto docs



#RUN apt-get update -y
#RUN apt-get upgrade -y

# --> packages for meta-spdxscanne
# scancode-toolkit
#RUN pip3 install scancode-toolkit
#RUN scancode --version

# pipx installieren (falls noch nicht geschehen)
RUN apt-get -y install --no-install-recommends pipx

# scancode-toolkit über pipx installieren und Pfad bereitstellen
RUN pipx install scancode-toolkit
ENV PATH="/root/.local/bin:$PATH"

RUN scancode --version

# bom
RUN apt-get -y install golang
RUN mkdir -p ~/projects/bom && \
    cd ~/projects/bom && \
    git clone https://github.com/kubernetes-sigs/bom.git && \
    cd bom/cmd/bom && \
    go build . && \
    mv bom /usr/local/bin/

RUN bom version
# <-- packages for meta-spdxscanner

# --> rber gcc-9
# RUN apt-get update && apt-get upgrade -y && apt-get install -y software-properties-common 
#python-software-properties
# RUN add-apt-repository ppa:ubuntu-toolchain-r/test -y && apt-get update
# RUN apt-get install -y gcc g++ gcc-9 g++-9
#RUN update-alternatives --remove-all gcc
 # --> libstdc++ 
 # we need a libstdc++6 for this to work:
 #   build/tmp/sysroots-uninative/x86_64-linux/usr/lib/libstdc++.so.6: version `GLIBCXX_3.4.26' not found 
 #   required by build/tmp/work/x86_64-linux/cmake-native/3.12.2-r0/build/Bootstrap.cmk/cmake 
 # RUN apt-get upgrade -y libstdc++6
 # fix? https://www.yoctoproject.org/pipermail/yocto/2019-April/044995.html
 #      https://www.yoctoproject.org/pipermail/yocto/2016-November/033134.html
 # <-- libstdc++
#RUN update-alternatives --install /usr/bin/gcc gcc /usr/bin/gcc-9 90 --slave /usr/bin/g++ g++ /usr/bin/g++-9
#RUN gcc -v
# <-- rber gcc-9

# --> honister needs some extra HOSTTOOLS
#RUN apt-get install -y liblz4-tool zstd
# <-- honister needs some extra HOSTTOOLS

# --> rber extra packages for ST stuff
#RUN DEBIAN_FRONTEND=noninteractive apt-get install -y tzdata
#RUN apt-get install -y libegl1-mesa libsdl1.2-dev libssl-dev pylint3 python3-git python3-jinja2 python3-pexpect python3-pip
#RUN apt-get install -y bsdmainutils
RUN apt-get install -y libssl-dev bsdmainutils libgmp-dev libmpc-dev
# we need this for the funny SD card image:
RUN apt-get install -y gdisk
# <-- rber extra packages for ST stuff

# --> rber repo @@@TODO
# repo is not a package for ub20 
#RUN apt-get install -y repo
# update repo for python3
COPY usr/bin/repo /usr/bin/repo
# <-- rber repo

# --> rber icecc
RUN apt-get install -y icecc
# <-- rber icecc

# --> rber icecream-sundae
RUN apt-get install -y g++ libcap-ng-dev libglib2.0-dev libicecc-dev liblzo2-dev libncursesw5-dev meson ninja-build
RUN mkdir -p ~/projects/icecream-sundae && \
    cd ~/projects/icecream-sundae && \
    git clone https://github.com/JPEWdev/icecream-sundae.git && \
    cd icecream-sundae/ && \
    mkdir builddir && \
    cd builddir/ && \
    meson .. --buildtype release && \
    ninja && \
    ninja install

RUN icecc --version
#RUN icecream-sundae --version
# <-- rber icecream-sundae

# --> rber gui
# just for testing
RUN apt-get install -y xterm
# this is actually needed for:
#   bitbake core-image-minimal -g -u taskexp
RUN apt-get install -y python3-gi gobject-introspection gir1.2-gtk-3.0
RUN apt-get install -y xdot
# <-- rber gui

# --> rber qemu
RUN apt-get install -y iptables
# <-- rber qemu

# --> rber skopeo and friends
# usr/local/bin/
# ├── convertSHA.sh
# ├── skopeo
# └── terrier

RUN apt-get install -y jq curl
COPY usr/local/bin/skopeo          /usr/local/bin/skopeo
COPY usr/local/bin/terrier         /usr/local/bin/terrier
COPY usr/local/bin/convertSHA.sh   /usr/local/bin/convertSHA.sh
COPY etc/containers/policy.json    /etc/containers/policy.json
# <-- rber skopeo and friends

# --> packages for meta-spdxscanne
# scancode-toolkit
#RUN pip3 install --upgrade pip setuptools wheel
#RUN pip3 install scancode-toolkit

# bom
#RUN mkdir -p ~/projects/icecream-sundae && \
#    pushd ~/projects/icecream-sundae && \
#    git clone https://github.com/JPEWdev/icecream-sundae.git && \
#    cd icecream-sundae/ && \
#    mkdir builddir && \
#    cd builddir/ && \
#    meson .. --buildtype release && \
#    ninja && \
#    ninja install && \
#    popd
# <-- packages for meta-spdxscanner

# We remove the user because we add a new one of our own.
# The usersetup user is solely for adding a new user that has the same uid,
# as the workspace. 70 is an arbitrary *low* unused uid on debian.
RUN userdel -r yoctouser && \
    userdel -r ubuntu && \
    mkdir /home/yoctouser && \
    groupadd -g 70 usersetup && \
    useradd -N -m -u 70 -g 70 usersetup && \
    chmod 755 /usr/bin/usersetup.py \
        /usr/bin/poky-entry.py \
        /usr/bin/poky-launch.sh \
        /usr/bin/restrict_groupadd.sh \
        /usr/bin/restrict_useradd.sh && \
    echo "#include /etc/sudoers.usersetup" >> /etc/sudoers

USER usersetup
ENV LANG=en_US.UTF-8

# Benutzer erstellen (falls nicht vorhanden)
#USER root
#RUN useradd -m pokyuser && \
#    echo "pokyuser ALL=(ALL) NOPASSWD:ALL" >> /etc/sudoers

#USER pokyuser

ENTRYPOINT ["/usr/bin/distro-entry.sh", "/usr/bin/dumb-init", "--", "/usr/bin/poky-entry.py"]
