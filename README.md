# Familybook 서버 설치

> 첫 서버 이미지가 공개되기 전입니다. 아래는 설치 안내이며, 실제 설치 파일은 첫 배포가 끝나면 이 저장소에 추가됩니다.

내 PC나 NAS에 가족 사진 서비스를 설치합니다. 이미 빌드된 Docker 이미지를 사용하므로 서버 소스를 받거나 빌드할 필요가 없습니다. 이 설치본은 **Immich와 Familybook을 함께 새로 설치**합니다. 이미 Immich를 운영 중이면 같은 PC에서 그대로 실행하지 마세요. 아래 포트를 쓰는 기존 설치와 충돌합니다.

## 1. 설치 파일 받기

**서버 요구사항**

| 항목 | 필요 조건 |
| --- | --- |
| 운영체제 | 64비트 Linux 권장. Windows는 Docker Desktop + WSL 2, macOS는 Docker Desktop |
| CPU | `amd64` 또는 `arm64`, 최소 2코어·권장 4코어. Immich v3 얼굴 인식은 `amd64`에서 x86-64-v2 이상 |
| 메모리 | Immich 기준 최소 6GB·권장 8GB. Docker Desktop에 할당한 메모리도 확인 |
| 디스크 | 사진 원본과 백업 공간 외에 썸네일·변환 영상 여유분(Immich 기준 평균 10–20%)과 DB 공간 필요. DB는 로컬 SSD 권장 |
| 소프트웨어·포트 | Docker 및 Compose 플러그인(`docker compose`), 이미지 다운로드용 인터넷, 비어 있는 로컬 포트 2283·2284 |

[ZIP 다운로드](https://github.com/illly/familybook-install/archive/refs/heads/main.zip) 또는 `git clone https://github.com/illly/familybook-install.git`. ZIP은 압축을 풀고 `compose.yaml`이 있는 폴더에서 아래 명령을 실행합니다. 사진이 쌓일 만큼 여유 공간이 있는 디스크를 고르세요. [Immich 요구 사양](https://docs.immich.app/install/requirements)도 확인하세요.

## 2. 설치 실행

**Windows:** [WSL 2](https://learn.microsoft.com/windows/wsl/install)를 준비하고 [Docker Desktop](https://docs.docker.com/desktop/setup/install/windows-install/)을 설치합니다. Docker Desktop에서 **Use the WSL 2 based engine**을 켜고 **Linux containers** 모드로 실행합니다. PowerShell에서:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\install.ps1
```

`Bypass`는 이 PowerShell 실행에만 적용됩니다. DB는 Docker의 Linux 볼륨에 보관하므로 Windows의 NTFS 폴더를 PostgreSQL에 직접 연결하지 않습니다.

**macOS / Linux:** macOS는 [Docker Desktop](https://www.docker.com/products/docker-desktop/), Linux는 [Docker Engine과 Compose 플러그인](https://docs.docker.com/compose/install/linux/)을 준비합니다. 터미널에서:

```sh
sh install.sh
```

설치 스크립트는 `.env`가 없을 때만 임의의 DB 비밀번호를 만들어 저장합니다. 첫 실행은 이미지 다운로드 때문에 시간이 걸릴 수 있습니다. 이미 `.env`가 있다면 덮어쓰지 않습니다.

## 3. 브라우저에서 첫 설정

1. [Immich](http://localhost:2283)를 열어 관리자 계정을 만들고 샘플 사진을 올립니다. 인물 인식 후 가족으로 볼 인물에 이름을 붙입니다.
2. Immich 관리자 계정 설정에서 Familybook에 사용할 API 키를 만듭니다.
3. `docker compose logs familybook`에서 `setup?token=…`이 있는 줄을 찾습니다. 출력 주소의 `<이 서버>`를 `localhost`로 바꿔 열고 API 키와 보여 줄 인물을 설정합니다. **설정 링크와 API 키는 공유하지 마세요.**
4. [Familybook](http://localhost:2284)에서 **관리자 로그인**을 열고 Immich 계정으로 로그인합니다. 가족의 Google 로그인은 별도 OAuth 설정이 필요합니다.

기본 상태에서는 두 서비스 모두 설치한 PC에서만 열립니다. 폰에서 같은 집 Wi-Fi로 연결하려면 `.env`에서 `FAMILYBOOK_BIND=0.0.0.0`으로 변경하고 `docker compose up -d --no-build familybook`을 실행하세요. 폰에는 `http://<서버 PC의 내부 IP>:2284`를 입력합니다. Immich 앱으로 사진을 백업하려면 `IMMICH_BIND=0.0.0.0`도 설정하고 `docker compose up -d --no-build immich-server`를 실행합니다. 방화벽은 신뢰하는 집 네트워크에서만 허용하고, 공유기에 2283·2284 포트를 직접 열지 마세요. 집 밖 접속은 별도의 HTTPS 구성으로 설정해야 합니다.

## 업데이트와 백업

공개 저장소에는 빌드와 테스트를 통과한 Familybook 이미지가 고정되어 있습니다. **공개 저장소가 업데이트되어도 설치한 PC가 자동으로 바뀌지는 않습니다.**

1. 먼저 `.env`, `library/`, `config-live/`, `state/`, Immich DB 백업을 별도 디스크에 보관합니다. [Immich 백업 안내](https://docs.immich.app/administration/backup-and-restore)를 참고하세요.
2. Git이면 `git pull --ff-only`, ZIP이면 새 ZIP의 배포 파일만 기존 폴더에 덮어씁니다. 개인 설정·데이터는 옮기거나 지우지 않습니다.
3. 아래 관리 스크립트에서 `update`를 실행합니다. Familybook만 바뀝니다. Immich 자체를 업그레이드할 때는 별도로 [릴리스 노트](https://github.com/immich-app/immich/releases)를 확인합니다.

### 관리 명령 (모든 OS)

- Windows: `powershell -NoProfile -ExecutionPolicy Bypass -File .\manage.ps1 status`
- macOS / Linux: `sh manage.sh status`

마지막의 `status`를 `logs`(Familybook 최근 로그), `setup`(첫 설정 링크), `start`(켜기), `stop`(끄기), `restart`(다시 시작), `update`(Familybook 이미지 갱신)로 바꿔 쓸 수 있습니다. 로그와 첫 설정 링크에는 비밀값이 들어갈 수 있으니 공유하지 마세요. **`docker compose down -v`는 DB 볼륨을 삭제합니다.**
