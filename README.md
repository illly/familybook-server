# Familybook 서버 설치

내 PC나 NAS에 가족 사진 서비스를 설치합니다. 이미 빌드된 Docker 이미지를 사용하므로 서버 소스를 받거나 빌드할 필요가 없습니다. **기존 Immich에는 Familybook만 연결**합니다. 자동으로 찾지 못하면 기존 Immich가 있는지 먼저 묻습니다.

**처음이라면:** [설치 ZIP 받기](https://github.com/illly/familybook-server/archive/refs/heads/main.zip) → 압축 풀기 → 아래의 설치 실행 → 브라우저에서 첫 설정. Git은 필요 없습니다.

Windows와 macOS의 그래픽 창에는 **서버 설치·설정**, **웹 서버 열기** 두 가지가 있습니다. 설치·관리 작업을 선택하면 해당 작업의 진행과 입력을 터미널에서 보여 줍니다. Immich 권한과 Tailscale 로그인은 브라우저나 각 서비스의 앱 화면에서 승인합니다.

## 1. 설치 파일 받기

**서버 요구사항**

| 항목 | 필요 조건 |
| --- | --- |
| 운영체제 | 64비트 Linux 권장. Windows는 Docker Desktop + WSL 2, macOS는 Docker Desktop |
| CPU | `amd64` 또는 `arm64`, 최소 2코어·권장 4코어. Immich v3 얼굴 인식은 `amd64`에서 x86-64-v2 이상 |
| 메모리 | Immich 기준 최소 6GB·권장 8GB. Docker Desktop에 할당한 메모리도 확인 |
| 디스크 | 사진 원본과 백업 공간 외에 썸네일·변환 영상 여유분(Immich 기준 평균 10–20%)과 DB 공간 필요. DB는 로컬 SSD 권장 |
| 소프트웨어·포트 | Docker 및 Compose 플러그인 2.24 이상(`docker compose version`), 이미지 다운로드용 인터넷, 비어 있는 로컬 포트 2283·2284 |

[ZIP 다운로드](https://github.com/illly/familybook-server/archive/refs/heads/main.zip) 또는 `git clone https://github.com/illly/familybook-server.git`. ZIP은 압축을 풀고 `compose.yaml`이 있는 폴더에서 아래 명령을 실행합니다. 사진이 쌓일 만큼 여유 공간이 있는 디스크를 고르세요. [Immich 요구 사양](https://docs.immich.app/install/requirements)도 확인하세요.

## 2. 설치 실행

**Windows:** ZIP을 푼 폴더에서 **`install.cmd`를 더블클릭**하고 **Server installation and settings → Install Familybook**을 고릅니다. [WSL 2](https://learn.microsoft.com/windows/wsl/install)나 [Docker Desktop](https://docs.docker.com/desktop/setup/install/windows-install/)이 빠졌으면 설치할지 묻습니다. 설치하려면 `y`를 누르고, 관리자 승인이나 재부팅이 나오면 화면 안내를 따르세요. Docker Desktop을 처음 열 때는 초기 설정을 마치고 **Use the WSL 2 based engine**과 **Linux containers**를 사용합니다. Docker가 켜진 후 `install.cmd`를 한 번 더 실행하세요. `winget`을 사용할 수 없는 PC에서는 위의 Docker 링크에서 직접 설치합니다. 설치가 끝나면 현재 사용자의 **시작 메뉴 → 모든 앱 → Familybook Server**에서 다시 열 수 있습니다.

이미 WSL 2와 Docker가 준비됐다면 PowerShell에서 직접 실행할 수도 있습니다.

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\install.ps1
```

`Bypass`는 이 PowerShell 실행에만 적용됩니다. DB는 Docker의 Linux 볼륨에 보관하므로 Windows의 NTFS 폴더를 PostgreSQL에 직접 연결하지 않습니다.

**macOS:** 압축을 푼 폴더에서 **`Familybook.command`**를 엽니다. 실행 권한 문제나 Finder에서 열기 제한이 있으면 폴더에서 터미널을 열고 `sh Familybook.command`를 실행할 수 있습니다. macOS가 Terminal을 제어할 권한을 물으면 설치를 진행하려는 경우에만 승인합니다. 설치 후에는 Finder에서 **이동 → 폴더로 이동 → `~/Applications` → Familybook Server.app**을 엽니다.

**Linux 또는 macOS 터미널 설치:** 압축을 푼 폴더에서 아래 명령을 실행합니다. Docker가 없으면 macOS는 이미 설치된 Homebrew, Linux는 `docker.io`와 `docker-compose-v2`를 제공하는 APT 환경에서 설치 여부를 묻습니다. 그 외에는 공식 설치 안내를 표시합니다.

```sh
sh install.sh
```

macOS의 Docker 초기 설정이나 Linux의 `sudo` 승인·Docker 접근 권한은 화면 안내를 따르세요. 설치기가 사용자 권한을 몰래 바꾸거나 Docker 그룹에 계정을 추가하지는 않습니다.

설치 스크립트는 첫 실행에서 같은 Docker의 Immich 컨테이너나 이 PC의 `localhost:2283`에서 실행 중인 Immich를 찾습니다. 기존 Immich에 연결하면 별도 Compose 프로젝트에서 Familybook만 실행하며 Immich의 DB·계정·파일을 건드리지 않습니다. 새 Immich 설치에서만 DB 비밀번호를 생성합니다. 첫 실행은 이미지 다운로드 때문에 시간이 걸릴 수 있고, 이미 `.env`가 있다면 덮어쓰지 않습니다.

`Is Immich already installed on this PC?`가 뜨면 이미 설치한 분은 **`y`**, 처음 설치하는 분은 **`n`**을 누르고 Enter를 누르세요. `y` 다음에는 이 PC에서 평소 접속하는 포트를 입력하세요. 주소가 `http://localhost:8283`이면 `8283`입니다.

### 기존 Immich가 다른 포트에 있을 때

Immich를 먼저 켭니다. 자동으로 찾지 못해 설치 여부를 물으면 `y`를 누르고 평소에 쓰는 포트(예: `8283`)를 입력합니다. 기존 Immich가 없는 경우에만 `n`을 누릅니다. 여러 Docker 컨테이너가 발견되면 `FAMILYBOOK_EXISTING_IMMICH`에 사용할 컨테이너 이름을 명시하세요.

다른 주소이거나 자동화에서 실행한다면 **Familybook 컨테이너에서 접속 가능한 주소**를 지정합니다. 아래 `8283`은 예시입니다. 자동화에서 오직 새 설치를 명시하려면 `FAMILYBOOK_INSTALL_NEW=1`을 사용합니다.

```powershell
$env:FAMILYBOOK_EXISTING_URL = 'http://host.docker.internal:8283'
powershell -NoProfile -ExecutionPolicy Bypass -File .\install.ps1
```

```sh
# Linux Docker Engine. macOS Docker Desktop은 familybook-host 대신 host.docker.internal 사용
FAMILYBOOK_EXISTING_URL=http://familybook-host:8283 sh install.sh
```

Linux에서 Immich가 루프백에서만 연결을 받으면 Docker에서는 접근하지 못할 수 있습니다. 이때 Docker에서 접근 가능한 사설 주소를 쓰세요. 설치기는 Familybook 컨테이너에서 실제로 Immich 응답을 확인하며, 실패해도 두 번째 Immich를 설치하지 않습니다. 첫 설정을 만들었다면 연결 주소 변경은 `.env`의 `IMMICH_URL`을 수정한 뒤 관리 스크립트의 `start`로 반영합니다.

## 3. 브라우저에서 첫 설정

1. [Immich](http://localhost:2283)를 엽니다. 새로 설치했다면 관리자 계정을 만들고 사진을 올립니다. 기존 설치라면 평소 쓰던 Immich 주소와 관리자 계정을 사용하세요. 인물 인식 후 가족으로 볼 인물에 이름을 붙입니다.
2. Immich 관리자 **계정 설정 → API 키 → 새 API 키**에서 Familybook 전용 키를 만듭니다. 사진과 인물 검색·열람 권한이 필요하고, Familybook의 앨범·태그 관리나 업로드 기능을 쓰면 해당 쓰기 권한도 필요합니다. 첫 설정 화면은 관리자 계정의 **모든 권한** 키를 안내합니다. 키 발급은 기존 서버 관리자가 직접 해야 하며 설치 스크립트는 관리자 비밀번호나 기존 키를 읽지 않습니다.
3. Windows는 PowerShell에서 `powershell -NoProfile -ExecutionPolicy Bypass -File .\manage.ps1 setup`, macOS/Linux는 터미널에서 `sh manage.sh setup`을 실행합니다. 출력된 `http://localhost:2284/setup?token=…` 링크를 브라우저에 붙여넣으세요. API 키를 확인한 뒤 **사람 추가**에서 Immich 이름을 검색하고 표시할 사람을 고릅니다. 생년월일도 여기서 입력할 수 있습니다. 링크가 없으면 잠시 기다렸다 다시 실행합니다. **설정 링크와 API 키는 공유하지 마세요.**
4. [Familybook](http://localhost:2284)에서 **관리자 로그인**을 열고 Immich 계정으로 로그인합니다. 가족의 Google 로그인은 별도 OAuth 설정이 필요합니다.

Familybook 로그인 세션은 Familybook이 새로 발급합니다. 설치 스크립트는 브라우저의 Immich 로그인 쿠키나 관리자 세션을 가져오지 않습니다.

### 선택 설정: Gemini·OpenAI·Typecast

기본 사진 열람에는 AI·음성 키가 필요 없습니다. 설치 중 선택 설정에 `y`로 답하면 아래 발급 주소와 숨김 입력 칸이 나옵니다. 원하는 키만 붙여넣고 나머지는 Enter로 넘기세요. 발급은 각 사이트에서 **본인 계정**으로 진행합니다.

| 서비스 | 발급하기 | 쓰임새 |
| --- | --- | --- |
| Google Gemini | [Google AI Studio](https://aistudio.google.com/apikey) → API 키 만들기 | AI 기능과 음성 합성 |
| OpenAI | [OpenAI API Keys](https://platform.openai.com/api-keys) → Create new secret key | 영상 편집 등. 관리 웹의 AI 설정에서도 등록 가능 |
| Typecast | [Typecast API Console](https://studio.typecast.ai/developers/api) → API 플랜 시작 후 키 확인 | 동영상 나레이션 |

키는 설치 폴더의 `familybook-ai.env`에 저장되고 Familybook에만 전달됩니다. 기존 파일은 재설치 때 덮어쓰지 않습니다. 나중에 처음 등록하려면 Windows는 `powershell -NoProfile -ExecutionPolicy Bypass -File .\ai-keys.ps1`, macOS/Linux는 `sh ai-keys.sh`를 실행하세요. 키를 교체하려면 `familybook-ai.env`에서 `GEMINI_API_KEY`, `OPENAI_API_KEY`, `TYPECAST_API_KEY` 줄을 직접 수정하세요. 변경 후 관리 명령 `start`를 실행합니다.

키 파일은 공유하거나 커밋하지 마세요. 키를 넣는 것만으로 외부 기능을 켜지는 않습니다. 외부 AI 기능을 켜면 사진·장면이나 받아쓴 말이 해당 서비스로 전송될 수 있고 요금이 발생할 수 있습니다.

### 선택 설정: 집 밖에서 Tailscale로 접속

설치 끝에 Tailscale 연결을 선택하면 서버 PC에 설치돼 있는지 확인합니다. 없으면 Windows는 `winget`, macOS는 기존 Homebrew, Linux는 이미 Tailscale을 제공하는 APT 환경에서 설치 여부를 묻습니다. 다른 환경이나 설치 실패 시에는 [Tailscale 공식 다운로드](https://tailscale.com/download)를 안내합니다. **폰의 Tailscale은 앱 스토어에서 따로 설치해야 하며, 관리 API 키나 인증 키는 입력하지 않습니다.**

1. 서버 PC와 폰에 Tailscale을 설치하고, 각 기기를 같은 Tailscale 네트워크에 로그인하거나 초대합니다.
2. 설치 마지막의 `Enable private HTTPS access for Familybook now?` 질문에 `y`로 답하면 설치기가 기존 설정을 확인하고 **Serve를 켭니다**. `n`이나 Enter는 건너뜁니다. 기존 Serve/Funnel 설정이 있거나 상태를 확인하지 못하면 아무것도 바꾸지 않습니다.
3. 필요할 때 Tailscale의 HTTPS 활성화 화면에서 승인하세요. Windows에서 권한 오류가 나면 관리자 터미널에서 `powershell -NoProfile -ExecutionPolicy Bypass -File .\tailscale-setup.ps1`을 다시 실행합니다. Mac/Linux에서는 `sh tailscale-setup.sh`로 다시 실행할 수 있습니다.
4. 출력된 `https://…ts.net` 주소를 Familybook의 밖 주소로 씁니다. 앱에서도 같은 주소를 입력합니다. Familybook의 로그인과 가족 승인은 여전히 필요합니다.

이 안내는 Tailscale 네트워크 안의 기기에서만 접속하는 **Serve** 기준입니다. 인터넷에 공개하는 **Funnel**은 설치기가 켜지 않습니다.

이 설치기가 새로 만든 서비스는 기본적으로 설치한 PC에서만 열립니다. 폰에서 같은 집 Wi-Fi로 연결하려면 `.env`에서 `FAMILYBOOK_BIND=0.0.0.0`으로 변경하고 관리 명령 `start`를 실행하세요. 폰에는 `http://<서버 PC의 내부 IP>:2284`를 입력합니다. 이 설치기로 새로 만든 Immich에 폰에서 백업하려면 `IMMICH_BIND=0.0.0.0`도 설정합니다. 방화벽은 신뢰하는 집 네트워크에서만 허용하고, 공유기에 2283·2284 포트를 직접 열지 마세요. 집 밖 접속은 별도의 HTTPS 구성으로 설정해야 합니다.

## 업데이트와 백업

**이미 설치했다면** 같은 폴더에서 `install.cmd` 또는 `sh install.sh`를 다시 실행하세요. 기존 설정을 유지한 채 **시작·복구, Familybook 업데이트, AI 키 변경, Tailscale, 자동 시작, 상태 확인** 중 하나만 고를 수 있습니다. AI 키는 새로 입력한 것만 교체하고 Enter로 넘긴 키는 그대로 둡니다.

시작 메뉴 바로가기와 macOS 앱은 설치 폴더를 가리킵니다. 설치한 뒤에는 폴더를 옮기지 마세요. 바로가기와 앱 등록은 **재부팅 시 자동 시작**과 별개입니다.

**재부팅 후 자동 시작**은 마지막 질문에 `y`라고 답하면 등록됩니다. Windows는 작업 스케줄러, macOS는 로그인용 LaunchAgent를 사용합니다. 두 OS에서 모두 사용자 로그인 후 시작하며, 설치 폴더를 그대로 둬야 합니다. Linux의 일반 Docker Engine은 동의 후 `docker.service`를 부팅 시 시작하도록 등록합니다. 이미 다른 방식으로 관리하는 Docker는 자동 등록하지 않습니다.

공개 저장소에는 빌드와 테스트를 통과한 Familybook 이미지가 고정되어 있습니다. **공개 저장소가 업데이트되어도 설치한 PC가 자동으로 바뀌지는 않습니다.**

1. 먼저 `.env`, `familybook-ai.env`(있다면), `library/`, `config-live/`, `state/`, Immich DB 백업을 별도 디스크에 보관합니다. [Immich 백업 안내](https://docs.immich.app/administration/backup-and-restore)를 참고하세요.
2. Git이면 `git pull --ff-only`, ZIP이면 새 ZIP의 배포 파일만 기존 폴더에 덮어씁니다. 개인 설정·데이터는 옮기거나 지우지 않습니다.
3. 아래 관리 스크립트에서 `update`를 실행합니다. Familybook만 바뀝니다. Immich 자체를 업그레이드할 때는 별도로 [릴리스 노트](https://github.com/immich-app/immich/releases)를 확인합니다.

### 관리 명령 (모든 OS)

- Windows: `powershell -NoProfile -ExecutionPolicy Bypass -File .\manage.ps1 status`
- macOS / Linux: `sh manage.sh status`

마지막의 `status`를 `logs`(Familybook 최근 로그), `setup`(첫 설정 링크), `start`(켜기), `stop`(끄기), `restart`(다시 시작), `update`(Familybook 이미지 갱신)로 바꿔 쓸 수 있습니다. 로그와 첫 설정 링크에는 비밀값이 들어갈 수 있으니 공유하지 마세요. **`docker compose down -v`는 DB 볼륨을 삭제합니다.**

### 설치가 중간에 멈추면

설치기는 Familybook이 응답한 뒤 완료 주소를 보여 줍니다. 이미지 내려받기가 일시적으로 끊기면 한 번 재시도합니다. 그 밖의 문제를 해결한 뒤 **같은 폴더에서 설치를 다시 실행**하세요. 기존 `.env`나 데이터는 덮어쓰지 않습니다.

| 화면에 보이는 문제 | 해결 방법 |
| --- | --- |
| Docker가 꺼져 있거나 권한이 없음 | Docker Desktop을 열거나 Linux에서 Docker 서비스와 내 계정의 접근 권한을 확인합니다. |
| 포트가 사용 중 | 이미 쓰는 프로그램을 확인합니다. Immich가 이미 있으면 새 설치 대신 기존 서버에 연결합니다. 모르는 프로그램은 임의로 중지하지 마세요. |
| 디스크 공간 부족 | Docker와 설치 디스크의 여유 공간을 확보합니다. Immich 볼륨이나 사진 폴더를 지우지 마세요. |
| 이미지를 받지 못함 | 최신 설치 ZIP인지와 공개 이미지 배포 상태를 확인합니다. 개인 레지스트리 비밀번호를 입력할 필요는 없습니다. |
| 기존 Immich 또는 Familybook이 응답하지 않음 | Immich가 켜져 있는지 확인하고 `status`와 `logs`를 실행합니다. 연결 주소를 수정하려면 `.env`의 `IMMICH_URL`을 고친 뒤 `start`를 다시 실행합니다. |
