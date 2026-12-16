#!/usr/bin/env bash
#
# dump scatter or yscatter curve plot commands for an arbitrary assignment metric
#
# for yscatter the x_i value for each value is its datum number (beginning with one)
# which is constructd by process_yscatter,
#
# for scatter the expected data is xi yi (unblocked)

# scripts must be able to declare their metric type so data processing cat take 
# place out of the repo tree
# - at image build time (dev and test) this is resolved by the build system using symlinks
#   (because it is a standard metrictype)
# - at "grader" time, we look for mediatype= tags at the first line of _any_ of the metric's
#   _<metric>-<exper>-plot.gplot files
case "${1}" in --type ) 
	name=${0##*/}
	for gplot in "${graderloc:-.}/_${name%-plot-cmds.sh}"-*-plot.gplot ; do 
		sed -n -Ee '1s/.*="([^"]*)".*$/\1/p' "${gplot}"
		break
	done
	exit 0
esac

# usage: yscatter-plots-cmds.sh Vars.sh [metric [exper]]
# ./yscatter-plots-cmds.sh Vars.sh [metric [exper]]
#
# If metric or exper are not provided, they default to __m__ and __x__ for eventual

set -e
source "${1}"
shift

metric=${1:-__m__}
exper=${2:-__x__}

# FIXME:  first plot line, as soon as example-ecdf -B options properly fixed up
#    \$FilledEx  using 1:2:3 with filledcurves lc rgbcolor "0xbb101010" notitle,\\
#
# FIXME:  the 2/sqrt(n) lines should insertable on a project by project basis
#         likewise the titles for GOLD, EXAMPLE and SIM curves
cat <<EoT
plot \\
	2/sqrt(n)               with dots         lc rgbcolor "0x00000000" title "±2/√n",\\
	-2/sqrt(n)              with dots         lc rgbcolor "0x00000000" notitle,\\
    \$GoldData              with points pt 7 ps 0.3 lc rgbcolor "green" title sprintf( "CORRECT N=%d", GOLD_RUNS ),\\
EoT

rec=255
dec=51
for exseed in ${EXAMPLE_SEEDS} ; do 
	v=`printf "%2x" $rec`
	case "${rec}" in
		255 ) cat <<EoT
	"-" with points pt 7 ps 0.3 lc rgbcolor "0x000000${v}"  title sprintf( "CORRECT N=1 (%d Seeds)", EXAMPLE_N ), \\
EoT
			;;
		* ) cat <<EoT
	"-" with points pt 7 ps 0.3 lc rgbcolor "0x000000${v}"  notitle, \\
EoT
			;;
	esac
	rec=`expr $rec - $dec`
done
cat <<EoT
    "_${metric}-${exper}-0-0.dat"                      with points pt 7 ps 0.3 lc rgbcolor "0x00ff0000"  title 'SIM N=1 results'
EoT

