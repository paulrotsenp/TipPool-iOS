#!/bin/bash
# Builds the app, runs the tests on two simulators, and pushes the pictures to design-check-temp.
cd "$(dirname "$0")" || exit 1
rm -rf out; mkdir -p out
xcodebuild build-for-testing -project TipPool.xcodeproj -scheme TipPool -destination 'generic/platform=iOS Simulator' -derivedDataPath dd CODE_SIGN_IDENTITY=- > out/build.log 2>&1
echo "build $?" > out/status.txt
grep -E 'error:|warning:' out/build.log | sort -u > out/issues.txt; tail -40 out/build.log > out/b && mv out/b out/build.log
run() { # name, device type, tests
  mkdir -p "out/$1"
  id=$(xcrun simctl create "check-$1" "$2") || { echo "$1 no simulator" >> out/status.txt; return; }
  xcrun simctl boot "$id"; xcrun simctl bootstatus "$id" > /dev/null
  xcrun simctl status_bar "$id" override --time 9:41 --batteryState discharging --batteryLevel 100 --wifiBars 3 --cellularBars 4 --cellularMode active
  TEST_RUNNER_SHOTS="$PWD/out/$1" xcodebuild test-without-building -project TipPool.xcodeproj -scheme TipPool -destination "id=$id" -derivedDataPath dd -parallel-testing-enabled NO $3 > "out/$1/test.log" 2>&1
  echo "$1 $?" >> out/status.txt
  grep -E 'error:|Test Case.*(passed|failed)|Executed' "out/$1/test.log" | cut -c1-300 | grep -v hapi > "out/$1/tests.txt"; rm "out/$1/test.log"
  xcrun simctl shutdown "$id"; xcrun simctl delete "$id"
}
xcrun simctl list devicetypes | grep iPhone > out/devicetypes.txt
big=$(grep -oE '^iPhone [0-9]+ Pro ' out/devicetypes.txt | sort -V | tail -1 | sed 's/ $//')
T=-only-testing:TipPoolUITests/DesignShots
run normal "$big" "-only-testing:TipPoolTests $T/testSettings $T/testMain $T/testPopups $T/testIndividual"
run small "iPhone SE (3rd generation)" "$T/testSettings $T/testLargeText"
git add -f out
git -c user.name=Rotsen -c user.email=328062969+paulrotsenp@users.noreply.github.com commit -qm "Design check pictures"
git push origin HEAD:design-check-temp
cat out/status.txt
