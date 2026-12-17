# syntax=docker/dockerfile:1

FROM ros:jazzy-ros-core-noble AS ros-base
SHELL ["/bin/bash", "-c"]

RUN if ! id ubuntu >/dev/null 2>&1; then \
      useradd --create-home --shell /bin/bash ubuntu; \
    fi

FROM ros-base AS build-tools
RUN apt-get update \
    && apt-get install -y --no-install-recommends \
        build-essential \
        cmake \
        python3-colcon-common-extensions \
        ros-jazzy-ament-cmake \
    && rm -rf /var/lib/apt/lists/*

FROM ghcr.io/astral-sh/ruff:0.15.0 AS ruff

FROM build-tools AS dev
RUN apt-get update \
    && apt-get install -y --no-install-recommends \
        clang-format \
        clangd \
        git \
        python3-rosdep \
        sudo \
    && rm -rf /var/lib/apt/lists/* \
    && printf '%s\n' 'ubuntu ALL=(root) NOPASSWD:ALL' > /etc/sudoers.d/ubuntu \
    && chmod 0440 /etc/sudoers.d/ubuntu \
    && install -d -o ubuntu -g "$(id -gn ubuntu)" /workspaces/ros2_ws
COPY --from=ruff /ruff /usr/local/bin/ruff
ENV HOME=/home/ubuntu
USER ubuntu
RUN printf '\n%s\n' 'source /opt/ros/jazzy/setup.bash' >> /home/ubuntu/.bashrc \
    && clangd --version \
    && clang-format --version \
    && ruff --version
WORKDIR /workspaces/ros2_ws
CMD ["bash"]

FROM build-tools AS builder
WORKDIR /opt/ros_ws
COPY src/ src/
RUN source /opt/ros/jazzy/setup.bash \
    && colcon build --merge-install --cmake-args -DCMAKE_BUILD_TYPE=Release

FROM ros-base AS runtime
WORKDIR /opt/ros_ws
COPY --from=builder /opt/ros_ws/install/ ./install/
COPY --chmod=755 docker/runtime-entrypoint.sh /usr/local/bin/ros2-runtime
ENV HOME=/home/ubuntu
USER ubuntu
RUN /usr/local/bin/ros2-runtime ros2 run ros2_container_smoke container_smoke
ENTRYPOINT ["/usr/local/bin/ros2-runtime"]
CMD ["ros2", "run", "ros2_container_smoke", "container_smoke"]
