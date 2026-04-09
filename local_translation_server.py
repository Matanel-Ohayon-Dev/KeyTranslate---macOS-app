#!/usr/bin/env python3
"""
Local AI Translation Server for KeyTranslate
Uses Helsinki-NLP OPUS-MT models (small, fast, CPU-friendly)
Compatible with PyTorch 2.2.2
"""

from flask import Flask, request, jsonify
from transformers import MarianMTModel, MarianTokenizer, M2M100ForConditionalGeneration, M2M100Tokenizer
import torch
import logging
from functools import lru_cache

# Configure logging
logging.basicConfig(level=logging.INFO)
logger = logging.getLogger(__name__)

app = Flask(__name__)

# Cache for loaded models (avoid reloading)
model_cache = {}

# Available translation pairs (lightweight models)
# Using Facebook's M2M100 for Hebrew since Helsinki doesn't have good he-en
AVAILABLE_MODELS = {
    "en-he": "Helsinki-NLP/opus-mt-en-he",  # English to Hebrew (works)
    "he-en": "facebook/m2m100_418M",  # Hebrew to English (multilingual model)
    "en-ar": "Helsinki-NLP/opus-mt-en-ar",  # English to Arabic
    "ar-en": "Helsinki-NLP/opus-mt-ar-en",  # Arabic to English
    "en-ru": "Helsinki-NLP/opus-mt-en-ru",  # English to Russian
    "ru-en": "Helsinki-NLP/opus-mt-ru-en",  # Russian to English
    "en-es": "Helsinki-NLP/opus-mt-en-es",  # English to Spanish
    "es-en": "Helsinki-NLP/opus-mt-es-en",  # Spanish to English
    "en-fr": "Helsinki-NLP/opus-mt-en-fr",  # English to French
    "fr-en": "Helsinki-NLP/opus-mt-fr-en",  # French to English
    "en-de": "Helsinki-NLP/opus-mt-en-de",  # English to German
    "de-en": "Helsinki-NLP/opus-mt-de-en",  # German to English
}

# Models that need special handling (M2M100)
SPECIAL_MODELS = {
    "he-en": {"model": "facebook/m2m100_418M", "src_lang": "he", "tgt_lang": "en"}
}

def load_model(model_name):
    """Load and cache a translation model"""
    if model_name in model_cache:
        logger.info(f"Using cached model: {model_name}")
        return model_cache[model_name]
    
    logger.info(f"Loading model: {model_name}")
    try:
        # Check if this is an M2M100 model
        if "m2m100" in model_name.lower():
            tokenizer = M2M100Tokenizer.from_pretrained(model_name)
            model = M2M100ForConditionalGeneration.from_pretrained(model_name)
        else:
            tokenizer = MarianTokenizer.from_pretrained(model_name)
            model = MarianMTModel.from_pretrained(model_name)
        
        # Use CPU for compatibility
        device = "cpu"
        model = model.to(device)
        model.eval()  # Set to evaluation mode
        
        model_cache[model_name] = (tokenizer, model, device)
        logger.info(f"Model loaded successfully: {model_name}")
        return model_cache[model_name]
    
    except Exception as e:
        logger.error(f"Failed to load model {model_name}: {e}")
        raise

def detect_language(text):
    """Simple language detection based on character ranges"""
    # Hebrew
    if any('\u0590' <= c <= '\u05FF' for c in text):
        return "he"
    # Arabic
    if any('\u0600' <= c <= '\u06FF' for c in text):
        return "ar"
    # Cyrillic (Russian)
    if any('\u0400' <= c <= '\u04FF' for c in text):
        return "ru"
    # Default to English
    return "en"

def translate_text(text, source_lang, target_lang, max_length=512):
    """Translate text using the appropriate model"""
    model_key = f"{source_lang}-{target_lang}"
    
    if model_key not in AVAILABLE_MODELS:
        raise ValueError(f"Translation pair {model_key} not supported")
    
    model_name = AVAILABLE_MODELS[model_key]
    tokenizer, model, device = load_model(model_name)
    
    # Handle M2M100 models differently (need source/target language setting)
    if model_key in SPECIAL_MODELS:
        special_config = SPECIAL_MODELS[model_key]
        tokenizer.src_lang = special_config["src_lang"]
        
        # Tokenize
        inputs = tokenizer(text, return_tensors="pt", padding=True, truncation=True, max_length=max_length)
        inputs = {k: v.to(device) for k, v in inputs.items()}
        
        # Generate with forced target language
        forced_bos_token_id = tokenizer.get_lang_id(special_config["tgt_lang"])
        with torch.no_grad():
            outputs = model.generate(
                **inputs, 
                forced_bos_token_id=forced_bos_token_id,
                max_length=max_length
            )
    else:
        # Standard Marian models
        inputs = tokenizer(text, return_tensors="pt", padding=True, truncation=True, max_length=max_length)
        inputs = {k: v.to(device) for k, v in inputs.items()}
        
        # Generate translation
        with torch.no_grad():
            outputs = model.generate(**inputs, max_length=max_length)
    
    # Decode
    translated = tokenizer.decode(outputs[0], skip_special_tokens=True)
    return translated

@app.route('/health', methods=['GET'])
def health_check():
    """Health check endpoint"""
    return jsonify({
        "status": "healthy",
        "pytorch_version": torch.__version__,
        "available_models": list(AVAILABLE_MODELS.keys())
    })

@app.route('/translate', methods=['POST'])
def translate():
    """
    Translate endpoint
    
    Request body:
    {
        "text": "Hello world",
        "source_lang": "en",  # optional, auto-detect if not provided
        "target_lang": "he"    # optional, defaults to en if source is not en, otherwise he
    }
    """
    try:
        data = request.get_json()
        
        if not data or 'text' not in data:
            return jsonify({"error": "Missing 'text' field"}), 400
        
        text = data['text']
        source_lang = data.get('source_lang')
        target_lang = data.get('target_lang')
        
        # Auto-detect source language if not provided
        if not source_lang:
            source_lang = detect_language(text)
            logger.info(f"Detected language: {source_lang}")
        
        # Auto-determine target language
        if not target_lang:
            if source_lang == "en":
                target_lang = "he"  # Default English to Hebrew
            else:
                target_lang = "en"  # Default everything else to English
        
        logger.info(f"Translating {source_lang} -> {target_lang}: {text[:50]}...")
        
        # Translate
        translated = translate_text(text, source_lang, target_lang)
        
        return jsonify({
            "translated_text": translated,
            "source_lang": source_lang,
            "target_lang": target_lang
        })
    
    except ValueError as e:
        logger.error(f"Translation error: {e}")
        return jsonify({"error": str(e)}), 400
    
    except Exception as e:
        logger.error(f"Unexpected error: {e}", exc_info=True)
        return jsonify({"error": "Internal server error"}), 500

@app.route('/models', methods=['GET'])
def list_models():
    """List available translation models"""
    return jsonify({
        "available_models": AVAILABLE_MODELS,
        "loaded_models": list(model_cache.keys())
    })

@app.route('/preload', methods=['POST'])
def preload_models():
    """Preload specific models to speed up first translation"""
    data = request.get_json()
    models_to_load = data.get('models', ['en-he', 'he-en'])
    
    loaded = []
    failed = []
    
    for model_key in models_to_load:
        if model_key not in AVAILABLE_MODELS:
            failed.append({"model": model_key, "reason": "not available"})
            continue
        
        try:
            load_model(AVAILABLE_MODELS[model_key])
            loaded.append(model_key)
        except Exception as e:
            failed.append({"model": model_key, "reason": str(e)})
    
    return jsonify({
        "loaded": loaded,
        "failed": failed
    })

if __name__ == '__main__':
    logger.info("Starting Local AI Translation Server")
    logger.info(f"PyTorch version: {torch.__version__}")
    logger.info(f"Available models: {list(AVAILABLE_MODELS.keys())}")
    
    # Preload English to Hebrew model (Hebrew to English uses larger M2M100, load on demand)
    logger.info("Preloading English→Hebrew model...")
    try:
        load_model(AVAILABLE_MODELS["en-he"])
        logger.info("English→Hebrew model preloaded successfully")
        logger.info("Hebrew→English model will be loaded on first use (larger model)")
    except Exception as e:
        logger.warning(f"Failed to preload model: {e}")
        logger.info("Models will be loaded on first use")
    
    # Start server
    app.run(host='127.0.0.1', port=5000, debug=False)