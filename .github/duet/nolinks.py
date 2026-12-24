# Takes the entitlement for links from the live site out of an entitlements file, so that no simulator asks about that site.
import plistlib, sys
p = sys.argv[1]
d = plistlib.load(open(p, "rb")); d.pop("com.apple.developer.associated-domains", None)
plistlib.dump(d, open(p, "wb"))
