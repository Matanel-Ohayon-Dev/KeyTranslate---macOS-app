import sys
from transformers import pipeline

translator = pipeline(
    "translation_en_to_he",
    model="Helsinki-NLP/opus-mt-en-he"
)

text = sys.argv[1]

result = translator(text)

print(result[0]['translation_text'])

