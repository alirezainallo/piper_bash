#!/usr/bin/env bash
set -euo pipefail

# --- config ---
#MODEL_PATH="./en_US-lessac-medium.onnx"
MODEL_PATH="./en_US-joe-medium.onnx"
#MODEL_PATH="./en_US-amy-medium.onnx"

INPUT_TEXT="text.txt"
OUTPUT_FOLDER="output"

# ask for output name
read -p "Enter output file name (without extension): " filename
if [[ -z "${filename}" ]]; then
  echo "Error: file name cannot be empty!" >&2
  exit 1
fi

# sanity checks
command -v piper >/dev/null 2>&1 || { echo "Error: piper not found in PATH."; exit 1; }
command -v ffmpeg >/dev/null 2>&1 || { echo "Error: ffmpeg not found in PATH."; exit 1; }
command -v iconv  >/dev/null 2>&1 || { echo "Error: iconv not found."; exit 1; }
[[ -f "${INPUT_TEXT}" ]] || { echo "Error: ${INPUT_TEXT} not found."; exit 1; }
[[ -f "${MODEL_PATH}" ]] || { echo "Error: model not found at ${MODEL_PATH}"; exit 1; }

# --- step 0: ensure UTF-8 text ---
echo "Checking text encoding and converting to UTF-8 if needed..."
TMP_UTF8="$(mktemp --suffix=.txt)"
converted="false"

# Try a list of likely encodings until one succeeds
# Order matters: UTF-8 first (no-op if already UTF-8), then Windows-1252 (0x92 issue), then a few common fallbacks.
for ENC in UTF-8 WINDOWS-1252 ISO-8859-1 ISO-8859-15 ISO-8859-9 KOI8-R UTF-16LE UTF-16BE; do
  if iconv -f "$ENC" -t UTF-8 "${INPUT_TEXT}" -o "${TMP_UTF8}" 2>/dev/null; then
    converted="true"
    break
  fi
done

if [[ "${converted}" != "true" ]]; then
  echo "Warning: auto-detect conversion failed; attempting CRLF strip and assuming Windows-1252..."
  # strip CRLF and try again as Windows-1252
  sed 's/\r$//' "${INPUT_TEXT}" > "${TMP_UTF8}.crfix" || true
  if iconv -f WINDOWS-1252 -t UTF-8 "${TMP_UTF8}.crfix" -o "${TMP_UTF8}" 2>/dev/null; then
    converted="true"
  else
    # As a last resort, copy as-is (may still fail in Piper, but we tried all reasonable codecs)
    cp "${INPUT_TEXT}" "${TMP_UTF8}"
  fi
  rm -f "${TMP_UTF8}.crfix" || true
fi

# Always strip CR (harmless if none)
sed -i 's/\r$//' "${TMP_UTF8}" || true

SOURCE_TXT="${TMP_UTF8}"

# --- step 1: create WAV with Piper ---
echo "Generating WAV file..."
piper --model "${MODEL_PATH}" --input_file "${SOURCE_TXT}" --output_file "${filename}.wav"

# --- step 2: convert WAV to MP3 ---
echo "Converting WAV to MP3..."
ffmpeg -y -i "${filename}.wav" -codec:a libmp3lame -qscale:a 2 "${OUTPUT_FOLDER}/""${filename}.mp3"

# --- cleanup ---
rm -f "${filename}.wav" "${TMP_UTF8}"

echo "Done! MP3 saved as: ${filename}.mp3"
