run:
	swiftc main.swift -framework AppKit -framework WebKit -o hack-app
	./hack-app >/tmp/hack.log 2>&1 &
	@echo "Hack app launched (PID $$!)"
