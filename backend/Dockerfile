FROM python:3.13-slim

WORKDIR /app

# uv 설치
RUN pip install --no-cache-dir uv

# 의존성 먼저 설치 (레이어 캐시)
COPY pyproject.toml uv.lock ./
RUN uv sync --frozen --no-dev
# 컨테이너 안의 `uv run`(서버 기동·migration·시드)이 실행 시점에 dev 의존성(pyright·ruff 등)을
# PyPI에서 다시 받지 않게 한다. 받으면 배포가 PyPI 상태에 묶이고 매번 느려진다.
ENV UV_NO_DEV=1

# 애플리케이션 복사
COPY . .

EXPOSE 8000

CMD ["uv", "run", "uvicorn", "app.main:app", "--host", "0.0.0.0", "--port", "8000", "--no-access-log"]
