extends SceneTree
## **"Days of food" means days.** A long playtest showed food running out much
## faster than the "days of food" figure on screen promised: 60 days of food,
## 20 days marched, and the screen read 33. This is the regression test for the fix.
##
## For every company size 1 to 9: the pack set so the screen reads 60, then a day at a
## time through `Travel.spend_a_day` (the one place a day's food is taken).
## **(1)** after 30 days the screen reads 30 (one either way); **(2)** the pack runs dry
## on day 60 (one either way). Headless.

const EXPECTED_CHECKS: int = 2

var _checks: int = 0
var _failures: int = 0

func _initialize() -> void:
	TestWatchdog.arm(self)
	print("")
	print("Days of food means days.")
	var rng := RandomNumberGenerator.new()
	rng.seed = 1
	var off_at_30: Array[String] = []
	var off_at_end: Array[String] = []
	var campaign = root.get_node("Campaign")
	campaign.begin(1)
	var one: CompanyMember = campaign.company.living_members()[0]
	for men in range(1, 10):
		# The campaign's own first man, copied: a man the game counts as living.
		var company: Company = campaign.company
		company.roster.clear()
		for i in men:
			company.roster.append(one.duplicate(true) if i > 0 else one)
		company.set("food_eaten", 0.0)
		company.gold = 100000
		company.supplies = int(ceil(60.0 * float(men) * Travel.FOOD_PER_MAN))
		var start: int = Travel.days_of_food(company)
		var at_30: int = -1
		var dry_on: int = -1
		for day in range(1, 80):
			Travel.spend_a_day(company, rng)
			if day == 30:
				at_30 = Travel.days_of_food(company)
			if company.supplies <= 0 and dry_on < 0:
				dry_on = day
		print("  %d men: the screen read %d with %d provisions; %d after 30 days; dry on day %d"
			% [men, start, int(ceil(60.0 * float(men) * Travel.FOOD_PER_MAN)), at_30, dry_on])
		if absi(at_30 - (start - 30)) > 1:
			off_at_30.append("%d men: %d" % [men, at_30])
		if absi(dry_on - start) > 1:
			off_at_end.append("%d men: day %d" % [men, dry_on])
	_ok(off_at_30.is_empty(), "(1) 30 days on, the screen reads 30 fewer (%s)" % str(off_at_30))
	_ok(off_at_end.is_empty(), "(2) the stock the screen called 60 days runs dry on day 60 (%s)" % str(off_at_end))
	_finish()

func _finish() -> void:
	print("")
	print("food_days_test: %d checks, %d failures" % [_checks, _failures])
	if _checks != EXPECTED_CHECKS:
		print("FAIL: ran %d checks, declared %d" % [_checks, EXPECTED_CHECKS])
		quit(1)
		return
	if _failures == 0:
		print("all checks passed")
	quit(1 if _failures > 0 else 0)

func _ok(passed: bool, said: String) -> void:
	_checks += 1
	if passed:
		print("  ok: %s" % said)
		return
	_failures += 1
	print("  FAIL: %s" % said)
