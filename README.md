# ROS 2 Jazzy в Docker

Один multi-stage Dockerfile для разработки в VS Code и запуска собранных ROS 2-пакетов. Общая база — официальный `ros:jazzy-ros-core-noble` с Ubuntu 24.04 внутри.

| Target | Содержимое | Тег в Docker Hub для Git-тега `v0.1.0` |
|---|---|---|
| `dev` | ROS 2, CMake, colcon, rosdep, clangd, clang-format, Ruff, rqt, RViz2 и утилиты отладки | `0.1.0-dev` |
| `runtime` | ROS 2, установленный workspace в `/opt/ros_ws/install`, запуск от обычного пользователя | `0.1.0` |

Оба тега будут содержать `linux/amd64` и `linux/arm64`. Docker на целевой машине выбирает архитектуру автоматически. Для Raspberry Pi 4/5 требуется 64-битная ОС. На Jetson Orin этот образ предназначен для ROS 2 на CPU. Доступ к CUDA и TensorRT требует отдельного образа и настройки контейнерного runtime под версию JetPack на устройстве.

## Разработка

1. Открой корень проекта в VS Code с расширением **Dev Containers** и выбери **Reopen in Container**. Нужен запущенный Docker с Buildx.
2. При первом открытии запускается `colcon build`. Встроенный терминал подхватывает базовое окружение ROS 2.
3. Чтобы проверить собранный пакет, выполни в терминале контейнера следующие команды.

```bash
source install/local_setup.bash
ros2 run ros2_container_smoke container_smoke
```

Для разработки `colcon_defaults.yaml` включает Debug, symlink-install и генерацию базы компиляции. После добавления исходников снова выполни `colcon build` из корня workspace. Файл `build/compile_commands.json` подхватывает clangd с аргументами из настроек VS Code. Форматирование C/C++ использует `.clang-format`. Для Python настроены Pylance и Ruff. Ruff также доступен в терминале командами `ruff check` и `ruff format`.

После публикации можно открывать VS Code с готовым dev-образом. Для этого замени объект `"build"` в настройках Dev Container на поле `"image": "your-dockerhub-user/ros2-jazzy:0.1.0-dev"` и вызови **Rebuild Container**.

### Утилиты dev-образа

| Что проверить | Команда |
|---|---|
| Граф узлов, сообщения, логи и графики сигналов | `rqt` → **Plugins** |
| Модель робота, одометрия и TF | `rviz2` |
| Запись и воспроизведение топиков | `ros2 bag` |
| Дерево преобразований | `ros2 run tf2_tools view_frames` |
| Сообщения геймпада | `ros2 run joy joy_node`, затем `ros2 topic echo /joy` |
| Команды скорости с клавиатуры | `ros2 run teleop_twist_keyboard teleop_twist_keyboard` |
| Устройства и сеть | `lsusb`, `evtest`, `ip`, `ss`, `ping` |
| Отладка C++ | `gdb` |

Чтобы читать физический геймпад из контейнера, предоставь ему доступ к соответствующему устройству ввода на Linux-хосте. Для проверки ROS 2 без подключения устройств можно запустить `ros2 run demo_nodes_cpp talker` и наблюдать `/chatter` в rqt.

### rqt и RViz2 в VS Code на Linux

Для локального Docker на Linux с X11 или XWayland выполни на хосте в графической сессии. Понадобится команда `xauth`.

```bash
(
  set -euo pipefail
  umask 077
  auth_dir="$HOME/.cache/ros2-container-starter"
  mkdir -p "$auth_dir"
  auth_file=$(mktemp "$auth_dir/Xauthority.XXXXXX")
  trap 'rm -f -- "$auth_file"' EXIT
  xauth nlist "$DISPLAY" | sed 's/^..../ffff/' | xauth -f "$auth_file" nmerge -
  test -s "$auth_file"
  mv -f -- "$auth_file" "$auth_dir/Xauthority"
)
```

Добавь эти два поля в `devcontainer.json` и выполни **Dev Containers: Rebuild Container**. Они передают X11-сокет и файл доступа только для чтения. Файл доступа обновляется повторным запуском команды на хосте при смене графической сессии.

```json
{
  "containerEnv": {
    "DISPLAY": "${localEnv:DISPLAY}",
    "XAUTHORITY": "/tmp/ros2-xauthority",
    "QT_X11_NO_MITSHM": "1"
  },
  "mounts": [
    "source=/tmp/.X11-unix,target=/tmp/.X11-unix,type=bind,readonly",
    "source=${localEnv:HOME}/.cache/ros2-container-starter/Xauthority,target=/tmp/ros2-xauthority,type=bind,readonly"
  ]
}
```

Запусти `rqt` или `rviz2` в терминале контейнера. Для программного рендеринга RViz2 используй `LIBGL_ALWAYS_SOFTWARE=1 rviz2`.

## Локальный запуск runtime

```bash
docker buildx build --target runtime --load -t ros2-jazzy:local .
docker run --rm ros2-jazzy:local
```

По умолчанию запускается проверочный C++-узел. Он инициализирует ROS 2, пишет `ROS 2 Jazzy runtime is ready` и завершается. Entrypoint подключает базу ROS 2 и установленный workspace перед запуском команды. Можно переопределить команду, например выполнить `docker run --rm ros2-jazzy:local ros2 pkg list`.

Для своего приложения положи пакеты в `src/` и укажи команду запуска в `CMD` стадии `runtime`. Дополнительные системные зависимости для запуска добавляй в `ros-base`, зависимости для сборки — в `build-tools`. Декларируй зависимости ROS 2 в `package.xml`. Для обмена ROS 2 между контейнером и хостом на Linux можно использовать `--network host`.

## GitHub Actions и Docker Hub

Создай репозиторий `ros2-jazzy` в своём пространстве Docker Hub и добавь файлы проекта в репозиторий GitHub. В GitHub открой **Settings → Secrets and variables → Actions** и задай следующие значения.

| Тип | Имя | Значение |
|---|---|---|
| Variable | `DOCKERHUB_USERNAME` | Твой логин Docker Hub |
| Secret | `DOCKERHUB_TOKEN` | Токен Docker Hub с правом записи |
| Variable, по желанию | `DOCKERHUB_REPOSITORY` | Имя репозитория в твоём пространстве. По умолчанию `ros2-jazzy` |

Pull request и ручной запуск проверяют сборку обеих архитектур. Push Git-тега формата `vMAJOR.MINOR.PATCH` собирает и публикует оба образа. Версии закрепляются явными тегами.

```bash
git tag v0.1.0
git push origin v0.1.0
```

Когда workflow завершится, подставь свой логин Docker Hub и проверь манифесты и запуск.

```bash
IMAGE=your-dockerhub-user/ros2-jazzy
docker buildx imagetools inspect "$IMAGE:0.1.0"
docker buildx imagetools inspect "$IMAGE:0.1.0-dev"
docker run --rm "$IMAGE:0.1.0"
```

Для приватного репозитория Docker Hub выполни `docker login` на машине, с которой будешь загружать образы.
