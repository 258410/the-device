FROM python:3.10.14-slim

# Install system dependencies
RUN apt-get update && apt-get install -y --no-install-recommends \
    cppcheck libbluetooth-dev libsdbus-c++-dev libgpiod-dev libyaml-cpp-dev \
    libjsoncpp-dev lsb-release make build-essential libssl-dev zlib1g-dev \
    libbz2-dev libreadline-dev libsqlite3-dev curl git libncursesw5-dev wget \
    xz-utils tk-dev libxml2-dev libxmlsec1-dev libffi-dev liblzma-dev libzstd-dev \
    && rm -rf /var/lib/apt/lists/*

# Install Python build tools
RUN pip install --upgrade pip setuptools wheel

# Install PlatformIO with compatible SCons
RUN pip install platformio 'scons==4.8.1'

# Set up PlatformIO data directory
ENV PLATFORMIO_CORE_DIR=/pio-core

# Create working directory
WORKDIR /build

# Entry point
ENTRYPOINT ["/bin/bash"]
