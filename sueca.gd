extends RefCounted

var NOMES = ["Tu","Manuel","Rosa","Tio Quim"]
const NAIPES = ["♠","♥","♣","♦"]
const TEXTO = ["Espadas","Copas","Paus","Ouros"]
const FACES = ["2","3","4","5","6","Q","J","K","7","A"]
const VALOR = [0,0,0,0,0,2,3,4,10,11]
var deck_rng = RandomNumberGenerator.new()
var hands = []
var trick = []
var captured=[[],[]]
var points = [0,0]
var wins = [0,0]
const GOAL=10
# Each scoring hand is a separate mark, even when consecutive hands score one each.
var marks=[[],[]]
var score:Array:
	get:
		var totals=[0,0]
		for team in 2:
			for value in marks[team]: totals[team]+=value
			totals[team]=mini(GOAL,totals[team])
		return totals
var turn = 0
var first = 0
var dealer=3
var shuffler=0
var cutter=2
var cut_size=20
var exposed=false
var up = 0
var last = ""

func deal():
	var deck = range(40)
	# Audio, animations and input must never advance the deck RNG.
	for i in range(deck.size()-1,0,-1):
		var j=deck_rng.randi_range(0,i)
		var tmp=deck[i]
		deck[i]=deck[j]
		deck[j]=tmp
	dealer=(first+3)%4
	cutter=(dealer+3)%4
	shuffler=(cutter+2)%4
	cut_size=deck_rng.randi_range(16,24)
	deck=deck.slice(cut_size)+deck.slice(0,cut_size)
	up=deck.pop_front()
	exposed=true
	hands = [[],[],[],[]]
	captured=[[],[]]
	points = [0,0]
	wins = [0,0]
	trick.clear()
	turn = first
	for i in 39:
		hands[(first+floori(i/10.0))%4].append(deck[i])
	hands[0].sort()
	hands[0].reverse()

func suit(c):
	return floori(c/10.0)

func legal():
	var h = hands[turn]
	if exposed and turn==dealer:
		h=h.duplicate()
		h.append(up)
	if trick.is_empty(): return h
	var same = h.filter(func(c): return suit(c)==suit(trick[0][1]))
	return same if same.size() else h

func power(c):
	return c%10 + (20 if suit(c)==suit(up) else 10 if suit(c)==suit(trick[0][1]) else 0)

func winner():
	var best = trick[0]
	for t in trick:
		if power(t[1])>power(best[1]): best=t
	return best

func cost(c):
	return VALOR[c%10]*3+c%10+(10 if suit(c)==suit(up) else 0)

func choose():
	var h = legal().duplicate()
	h.sort_custom(func(a,b): return cost(a)<cost(b))
	if trick.is_empty():
		for c in h:
			if c%10==9 and suit(c)!=suit(up): return c
	elif winner()[0]%2!=turn%2:
		for c in h:
			if power(c)>power(winner()[1]): return c
	elif trick.size()==3 or winner()[1]%10==9:
		h.sort_custom(func(a,b): return VALOR[a%10]>VALOR[b%10])
	return h[0]

func play(c,remote=false):
	if not remote: assert(c in legal())
	if exposed and c==up:
		exposed=false
	else:
		if remote and c not in hands[turn]: hands[turn].erase(-1)
		else: hands[turn].erase(c)
	trick.append([turn,c])
	turn=(turn+1)%4

func collect():
	turn=winner()[0]
	var n=0
	for t in trick:
		captured[turn%2].append(t[1])
		n+=VALOR[t[1]%10]
	points[turn%2]+=n
	wins[turn%2]+=1
	if exposed and wins[0]+wins[1]==3:
		exposed=false
		hands[dealer].append(up)
		if dealer==0:
			hands[0].sort()
			hands[0].reverse()
	trick.clear()
	return n

func match_over():
	return score.max()>=GOAL

func tally():
	var w=0 if points[0]>60 else 1
	var delta=4 if wins[w]==10 else 2 if points[w]>=91 else 1 if points[w]>60 else 0
	if delta>0: marks[w].append(delta)
	first=(first+1)%4
	if delta==0: return "Empate"
	var result="Ganhámos a mão" if w==0 else "Eles ganharam a mão"
	return result+[""," · Um risco"," · Dois riscos",""," · Bandeira!"][delta]
