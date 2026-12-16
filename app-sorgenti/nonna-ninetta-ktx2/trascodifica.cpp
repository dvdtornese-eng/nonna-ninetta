// Trascodificatore KTX2 di Nonna Ninetta: un involucro minimo in C attorno al trascodificatore Basis Universal (v1.60).
//
// Perché esiste: il trascodificatore che accompagna three.js usa «embind», che a ogni avvio costruisce funzioni con
// new Function(): la CSP del gioco lo vieta (Davide ha permesso solo 'wasm-unsafe-eval', 12/12/2026). Questo modulo
// esporta poche funzioni C semplici, senza JavaScript generato: lo usa ktx2.js con WebAssembly.instantiate e basta.
//
// Tutti gli indirizzi sono puntatori a 32 bit nella memoria del modulo (niente BigInt in JavaScript).
#include <stdint.h>
#include <stdlib.h>
#include <string.h>
#include "basisu_transcoder.h"

#define ESPORTA(nome) __attribute__((export_name(nome))) extern "C"

using namespace basist;

ESPORTA("nt_inizializza") void nt_inizializza() { basisu_transcoder_init(); }
ESPORTA("nt_alloca") void* nt_alloca(uint32_t n) { return malloc(n ? n : 1); }
ESPORTA("nt_libera") void nt_libera(void* p) { free(p); }

// Apre un file KTX2 già copiato nella memoria del modulo. Restituisce 0 se il file non è valido.
// I dati devono restare in memoria finché il file non si chiude (il trascodificatore non li copia).
ESPORTA("nt_apri") ktx2_transcoder* nt_apri(const uint8_t* dati, uint32_t n)
{
	ktx2_transcoder* t = new ktx2_transcoder();
	if (!t->init(dati, n)) { delete t; return nullptr; }
	return t;
}

ESPORTA("nt_chiudi") void nt_chiudi(ktx2_transcoder* t) { delete t; }

// Scrive in «u» (10 interi a 32 bit): larghezza, altezza, livelli, strati, facce, tipo (0 ETC1S, 1 UASTC, 2 altro),
// alfa (0/1), funzione di trasferimento DFD (2 = sRGB), bandiere DFD, numero di livelli con dati.
ESPORTA("nt_info") void nt_info(const ktx2_transcoder* t, uint32_t* u)
{
	u[0] = t->get_width(); u[1] = t->get_height(); u[2] = t->get_levels() ? t->get_levels() : 1;
	u[3] = t->get_layers(); u[4] = t->get_faces();
	u[5] = t->is_etc1s() ? 0 : (t->is_uastc() ? 1 : 2);
	u[6] = t->get_has_alpha() ? 1 : 0;
	u[7] = t->get_dfd_transfer_func(); u[8] = t->get_dfd_flags(); u[9] = u[2];
}

ESPORTA("nt_comincia") uint32_t nt_comincia(ktx2_transcoder* t) { return t->start_transcoding() ? 1 : 0; }

// Misure del livello «l» (strato 0, faccia 0) in «u» (4 interi): larghezza e altezza vere, blocchi in x e in y.
ESPORTA("nt_livello") uint32_t nt_livello(const ktx2_transcoder* t, uint32_t l, uint32_t* u)
{
	ktx2_image_level_info i;
	if (!t->get_image_level_info(i, l, 0, 0)) return 0;
	u[0] = i.m_orig_width; u[1] = i.m_orig_height; u[2] = i.m_num_blocks_x; u[3] = i.m_num_blocks_y;
	return 1;
}

// Byte che servono per il livello trascodificato nel formato «f» (numeri di transcoder_texture_format).
ESPORTA("nt_byte") uint32_t nt_byte(uint32_t f, uint32_t w, uint32_t h)
{
	return basis_compute_transcoded_image_size_in_bytes((transcoder_texture_format)f, w, h);
}

// Trascodifica il livello «l» nel formato «f» dentro «uscita» (grande «byte» byte). 1 = riuscito.
ESPORTA("nt_trascodifica") uint32_t nt_trascodifica(ktx2_transcoder* t, uint32_t l, void* uscita, uint32_t byte, uint32_t f)
{
	const transcoder_texture_format tf = (transcoder_texture_format)f;
	uint32_t dimensione;
	if (basis_transcoder_format_is_uncompressed(tf)) dimensione = byte / basis_get_uncompressed_bytes_per_pixel(tf);
	else dimensione = byte / basis_get_bytes_per_block_or_pixel(tf);
	return t->transcode_image_level(l, 0, 0, uscita, dimensione, tf, 0) ? 1 : 0;
}
