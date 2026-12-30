# Seeded RNG (mulberry32): same seed, same sequence; values inside the range.
extends RefCounted

const SimRng = preload("res://sim/rng.gd")

const UINT32_MAX: int = 4294967295

# First ten values of mulberry32 with seed 1, kept from the previous base.
const SEED1_GOLDEN: Array[int] = [
	2693262067, 11749833, 2265367787, 4213581821, 4159151403,
	1207330352, 2632122864, 3095568220, 1828783984, 4272732017,
]


func test_same_seed_gives_same_sequence() -> Variant:
	var first := SimRng.new(12345)
	var second := SimRng.new(12345)
	for i in range(50):
		var a: int = first.next_u32()
		var b: int = second.next_u32()
		if a != b:
			return "valor %d: %d != %d com a mesma semente" % [i, a, b]
	return true


func test_seed1_matches_golden_sequence() -> Variant:
	var rng := SimRng.new(1)
	for i in range(SEED1_GOLDEN.size()):
		var value: int = rng.next_u32()
		if value != SEED1_GOLDEN[i]:
			return "semente 1, valor %d: veio %d, esperado %d" % [i, value, SEED1_GOLDEN[i]]
	return true


func test_different_seeds_diverge() -> Variant:
	var first := SimRng.new(1)
	var second := SimRng.new(2)
	for i in range(10):
		if first.next_u32() != second.next_u32():
			return true
	return "sementes 1 e 2 deram a mesma sequencia"


func test_reseed_restarts_the_sequence() -> Variant:
	var rng := SimRng.new(7)
	var first: int = rng.next_u32()
	rng.next_u32()
	rng.reseed(7)
	if rng.next_u32() != first:
		return "reseed(7) nao voltou ao inicio da sequencia"
	var fresh := SimRng.new(7)
	if fresh.next_u32() != first:
		return "reseed(7) difere de um gerador novo com a semente 7"
	return true


func test_next_u32_stays_in_uint32() -> Variant:
	var rng := SimRng.new(99)
	var previous: int = rng.state()
	for i in range(200):
		var value: int = rng.next_u32()
		if value < 0 or value > UINT32_MAX:
			return "next_u32() veio %d, fora de [0, 2^32 - 1]" % value
		if rng.state() == previous:
			return "o estado do gerador nao mudou no valor %d" % i
		previous = rng.state()
	return true


func test_next_range_stays_in_range() -> Variant:
	var rng := SimRng.new(2024)
	for max_exclusive in [1, 2, 3, 10, 1000, 2147483648]:
		var seen_low: bool = false
		var seen_high: bool = false
		for i in range(100):
			var value: int = rng.next_range(max_exclusive)
			if value < 0 or value >= max_exclusive:
				return "next_range(%d) veio %d, fora de [0, %d)" % [max_exclusive, value, max_exclusive]
			if value == 0:
				seen_low = true
			if value == max_exclusive - 1:
				seen_high = true
		if max_exclusive <= 3 and not (seen_low and seen_high):
			return "next_range(%d) nao cobriu os extremos em 100 sorteios" % max_exclusive
	return true
