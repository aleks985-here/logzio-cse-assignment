FROM python:3.11-slim

WORKDIR /app

# Install Python deps
COPY app/requirements.txt /app/requirements.txt
RUN pip install --no-cache-dir -r /app/requirements.txt

# Copy source code
COPY app/ /app/

ENV PORT=5000
EXPOSE 5000

# Run with gunicorn (production server)
CMD ["gunicorn", "-w", "2", "-b", "0.0.0.0:5000", "main:app"]
