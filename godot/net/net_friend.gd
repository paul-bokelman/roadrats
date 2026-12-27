class_name NetFriend
extends RefCounted
## A friend who can be invited, or whose game can be joined (see Net.friends).

var id := 0
var name := ""
var online := false
var target := ""       ## give this to Net.join to join their game; empty when they aren't in one
