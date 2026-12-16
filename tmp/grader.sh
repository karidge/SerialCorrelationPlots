#!/usr/bin/env bash

SRCDIR="src"
ASSIGNNAME="serialcorrelationplots"
EXPERNAMES="exA,exB,exC,exX,exY,exZ"
EXPERPARAMS="W n J lambda nu"
exA="20,400,50,1,0.4"
exB="20,40000,50,1,0.4"
exC="1000,1000,300,1,0.1"
exX="1000,1000,300,1.423,0.524"
exY="1000,1000,300,1.423,0.624"
exZ="10000,1000,300,1.423,0.624"
EXPERS="exA exB exC exX exY exZ"
METRICS="ti rj rJay"

GOLD_SEED=18424598
GOLD_RUNS=300
EXAMPLE_SEEDS="256 7267 457"
EXAMPLE_N=3
EXAMPLE_RUNS=100
GRADE_SEED=9206545
GRADE_RUNS=200




_experiment_values()
{
	if test "${EXPERNAMES/${1}/}" != "${EXPERNAMES}" ; then
		echo "${!1}"
	else
		echo "${1}"
	fi
}

unpack_experiment()
{
	test -z "${EXPERPARAMS}" && { echo >&2 "unpack_experiment requires EXPERPARAMS in environment." ; exit 1; }
	local rem="`_experiment_values "${1}"`"
	for v in ${EXPERPARAMS}; do 
		echo -n "${2} ${v}=${rem%%,*};" " "
		rem=${rem#*,}
	done
	test "${rem#,*}" != "${rem}" && { echo >&2 "misconfigured experiment params for '${1}', lingering data." ; exit 1; }
}

sedsr_experiment_params()
{
	test -z "${EXPERPARAMS}" && { echo >&2 "sedsr_experiment_params requires EXPERPARAMS in environment." ; exit 1; }
	local rem="`_experiment_values "${1}"`"
	for v in ${EXPERPARAMS}; do 
		echo -n "-e s/__${v}__/${rem%%,*}/g" " "
		rem=${rem#*,}
	done
	test "${rem#,*}" != "${rem}" && { echo >&2 "misconfigured experiment params for '${1}', lingering data." ; exit 1; }
}

process_metric()
{
	local m="${1%%-*}"
	local m="${m#_}"
	local m="${m#_}"  # there may be up to two leading _'s
	local pcsh mtype
	if test -L "${m}-plot-cmds.sh" ; then
		pcsh=`readlink "${m}-plot-cmds.sh"`
		pcsh="${pcsh##*/}"
		mtype="${pcsh%-plot-cmds.sh}"
	elif test -x "${graderloc}/${m}-plot-cmds.sh" ; then
		mtype=`"${graderloc}/${m}-plot-cmds.sh" --type`
	fi
	case `type -t process_${mtype}`:`type -t "${graderloc:-.}/process_${mtype}"`:${mtype} in
		*:file:* )
			./process_${mtype} "${1}"
			return 0
			;;
		function::* )
			eval process_${mtype} "${1}"
			return $?
			;;
		::scatter )
			cat "${1}"
			return $?;
			;;
	esac
	echo >&2 "process_metric:  unknown metric type for '${m}'; is '${m}-plot-cmds.sh' properly configured?"
	exit 1
}

process_ecdf()
{
	lineswithdata "${1}" | sort -g | "${SIMGRADING}/ecdf" 
}

process_blockci()
{
	#
	case "${CIB_RSAMPLE}" in
		[1-9]* ) sort -R "${1}" | head -n "${CIB_RSAMPLE}" ;;
		* ) cat "${1}" ;;
	esac | awk '{ w=$NF - $1; printf( "%s\t%.12g\t%s\t%.12g\n", $1, ($NF==3 ? $2 : ($1+$2)/2.0), ($NF==3 ? $3 : $2), w ); }' |\
		sort -g -k 2,4 | tee k.dat |\
		awk '{ w=$3 - $1; printf( "%d %.12g %s\n%d %.12g %s\n\n", NR, w, $1, NR, w, $3 ); }'
}

process_yscatter()
{
	awk '{print NR, $1}' "${1}"
}

process_overlaidci()
{
	process_blockci "${1}"
}


rubric_line_item()
{
	local i=`case $1:$2 in
		*:ti ) echo 0 ;; 
		*:rj ) echo 1 ;; 
		*:rJay ) echo 2 ;; 
		* ) echo 999 ; return 0 ;;
	esac`
	expr 5 + $i
}

experiment()
{
	local theSIM="${1}"
	local exper="${2}"
	local RUNS="${3}"
	local SEED="${4}"		
	local touchformattingfile="${5:-/dev/null}"
	local missingdata=0
	local residfmt="__residual-%s-%s-%d.%s"
	local residrand
	local residoutput

	eval "`unpack_experiment ${2} local`"
	local loopruns=${RUNS}
	local gold=0
	test ${SEED} -eq ${GOLD_SEED} -a ${RUNS} -eq ${GOLD_RUNS} && gold=1

    for ((i=0; i<${loopruns}; i++)); do 
        test $(( $i % 50 )) -eq 0 && echo -n >&2 $i " "
		test_run -Q "${theSIM}" <(Random $(( SEED * (2*i+1) )) ) \
			                    <(Random $(( SEED * (2*i+1) + 1 )) ) \
								${W} ${n} ${J} ${lambda} ${nu} \
    	| "${SIMGRADING}/output-pipe"
	done | ( run_checknumeric s8+ && touch "${touchformattingfile}" ) | awk \
		    -v J=${J} -v gold=${gold} -v loopruns=${loopruns} \
            -v dat1=__ti-${exper}-$SEED-$RUNS.dat \
            -v dat2=__rj-${exper}-$SEED-$RUNS.dat \
            -v dat3=__rJay-${exper}-$SEED-$RUNS.dat \
            'BEGIN { \
				split("",dat);  \
			}{                  \
    			ir=(NR-1) % (J+1);  \
				if( ir == 0 ) {  \
					print $1 >dat1;  \
				} else { \
					ir--;
					if( NR <= J+1 ) { \
						dat[ir] = $1; \
					} else if( gold==1 ) { \
						dat[ir] += $1; \
					}    \
					if( ir == J-1 ) {  \
						print $1 >dat3;  \
					} \
				}    \
			} END {  \
				if( gold == 1 ) {      \
					for( k in dat ) {  \
						dat[k] /= loopruns;  \
					}  \
				}      \
				for( k=0; k<J; k++ ) {  \
					print dat[k] >dat2;  \
				}  \
			}'
	echo ${RUNS} >&2

	for m in ${METRICS} ; do 
		case "${m}" in
			ti|rJay )
			    test `ncdat "__${m}-${exper}-${SEED}-${RUNS}.dat"` -ne ${loopruns} && missingdata=1   
				;;
			rj )
			    test `ncdat "__${m}-${exper}-${SEED}-${RUNS}.dat"` -ne ${J} && missingdata=1   
				;;
		esac
	done

	for m in ${METRICS} ; do 
		for x in _${m}-${exper}-${SEED}-${RUNS}.dat ; do
			process_metric "_${x}" >${x}
		done
	done

	return ${missingdata}
}


###
# SIMS and usage should be defined before sourcing sim-lib.sh
###
SIMS=scplots
usage()
{
	cat <<EoT
ASSIGNMENT SPECIFIC OPTIONS 

  $ /assignment/specific/path/grader.sh . [RUNS [SEED]]

Where

  . is the SIM location (required first parameter)

  RUNS is the number of RUNS to use for SIM execution and plot generation

  SEED is a positive integer for a SEED to use for random file inputs

To retain residual data files to (maybe) assist in debugging, export

  $ export GRADER_SAVE_RESIDUALS=${SIMS}

EoT
}

# if SIMGRADING is unknown
test -z "${SIMGRADING}" -a -r ~khellman/SIMGRADING/sim-lib.sh && ~khellman/SIMGRADING/setup.sh ~khellman/SIMGRADING
if ! test -r "${SIMGRADING}/sim-lib.sh" ; then
	cat >&2 <<EoT
ERROR:  SIMGRADING is not in your environment or SIMGRADING/sim-lib.sh cannot
be found.  Have you followed the grader tarball setup.sh instructions on the
assignment's Wiki page?
EoT
	exit 1
fi

test -n "${SIMGRADING}" && source "${SIMGRADING}/sim-lib.sh"
source "${GRADERDIR}/grader-exec.sh"

set -e

RUNS=${1:-${GRADE_RUNS}}
SEED=${2:-${GRADE_SEED}}

tallydir=`create_tally_dir 1 TYPE=man MAX=5 "Documentation submission requirements"`


tallydir=`create_tally_dir 2 TYPE=auto MAX=0 "Missing and truncated random.dat handled correctly"`

cat <<EoT |grader_msg 
Running SIM with non-existent trace file(s).  These runs should exit with non-zero
status and without OUTPUT lines...
EoT
set +e   # disregard exit status
for S in ${SIMS} ; do 
	tally_nonexist_tracefile "${tallydir}/dne-random"   "${simloc}/SIM" MISSINGRANDOM <(Random)     20000 80000 300 3 .3 
	tally_nonexist_tracefile "${tallydir}/dne-random"   "${simloc}/SIM" <(Random)     MISSINGRANDOM 20000 80000 300 3 .3 
	tally_nonexist_tracefile "${tallydir}/dne-random"   "${simloc}/SIM" MISSINGRANDOM MISSINGRANDOM 20000 80000 300 3 .3 
	tally_truncated_tracefile "${tallydir}/trunc-random" "${simloc}/SIM" TRUNCRANDOM_1000   <(Random)     20000 80000 300 3 .3 
	tally_truncated_tracefile "${tallydir}/trunc-random" "${simloc}/SIM" <(Random)     TRUNCRANDOM_3   20000 80000 300 3 .3 
	tally_truncated_tracefile "${tallydir}/trunc-random" "${simloc}/SIM" TRUNCRANDOM_423   TRUNCRANDOM_542   20000 80000 300 3 .3 
done





tally_formatting_dir=`create_tally_dir 3 TYPE=auto MAX=0 'SCALE=floor MAX' "OUTPUT meets formatting requirements"`
tally_allresults_dir=`create_tally_dir 4 TYPE=auto MAX=0 'SCALE=floor MAX' 'SIM generates all results (no missing data points)'`

#FLOORS=5
#VATORS=500
#DAYS=1
#grader_msg <<EoT
#Testing with FLOORS=${FLOORS} ELEVATORS=${VATORS} DAYS=${DAYS} as a consistency
#check. Each person gets their own elevator (which is NOT the same as each
#elevator is used exactly once...). Should result in output of 
#  stops=2 maxq=0 avgdelay=0 stddelay=0 
#EoT
#test_run "${simloc}/SIM" ${FLOORS} ${VATORS} <("${SIMGRADING}/Random" ${SEED}) ${DAYS} | \
#	"${SIMGRADING}/output-pipe" | ( tr '\n' ' '; echo ) | \
#while read stops maxq avgdelay stddelay ; do
#	test_sim_result       2.00000  ${stops}     STOPS        2.00000 "${tally_consist_dir}"
#	test_sim_result       0        ${maxq}      MAXQ         0       "${tally_consist_dir}"
#	avgdelay=${avgdelay/-0.00000/0.00000}
#	avgdelay=${avgdelay/+0.00000/0.00000}
#	test_sim_result       0.00000  ${avgdelay}  AVGDELAY     0.00000 "${tally_consist_dir}"
#	test_sim_result       0.00000  ${stddelay}  STDDELAY     0.00000 "${tally_consist_dir}"
#done
#bad_consist_metrics=`find "${tally_consist_dir}" -name '*.bad' | while read b; do b="${b##*/}"; b="${b%.bad}"; echo ${b} ; done`
#if test -z "${bad_consist_metrics}" >/dev/null ; then
#	grader_msg <<EoT
#Consistency check FLOORS=${FLOORS} ELEVATORS=${VATORS} DAYS=${DAYS} passed.
#EoT
#else
#	grader_msg <<EoT
#Consistency checks for ${bad_consist_metrics} failed.  CTRL-C now to inspect temporary files.
#EoT
#	grader_keystroke
#fi
#echo

if on_gradescope_image ; then 
	create_tally_dir  5 TYPE=man MAX=10 "ti results for all experiments" >/dev/null
	create_tally_dir  6 TYPE=man MAX=10 "rj results for all experiments" >/dev/null
	create_tally_dir  7 TYPE=man MAX=10 "rJay results for all experiments" >/dev/null
fi

grader_msg <<EoT
Running several SIM experiments with varying W, n, J, arrival and service rates.This
may take some time ...
If the test exits with a "checknumeric" error, then one of your OUTPUT values
are improperly formatted (or missing data has confused the format analysis).
EoT
set -e
missingdata=0
for S in ${EXPERS} ; do
	eval "`unpack_experiment ${S}`"
	grader_msg <<EoT
Running W=${W} n=${n} J=${J} with arrival rate ${lambda} and service rate ${nu}.
EoT
	tally_mark_good "${tally_allresults_dir}/${S}"
	experiment "${simloc}/SIM" ${S} ${RUNS} ${SEED} "${tally_formatting_dir}/${S}.good"

	if test $? -gt 0 ; then 
		# missing data
		tally_mark_bad "${tally_allresults_dir}/${S}"
		grader_msg <<EoT
ERROR: missing data for experiment ${S}.
EoT
		grader_keystroke
	fi

	if ! test -f "${tally_formatting_dir}/${S}.good" ; then 
		# formatting issue, error message has been displayed by checknumeric
		tally_mark_bad "${tally_formatting_dir}/${S}"
		grader_keystroke
	fi

    grader_msg <<EoT
... generating comparison plots for ${S} ...
EoT
    for x in ${METRICS} ; do 
		gplotpdf ${x} ${S} ${RUNS} ${SEED} `rubric_line_item $S $x`
    done

	grader_cleanup_experiment ${missingdata} "${METRICS}" "${S}" "${RUNS}" "${SEED}"

    grader_save_residuals ${S}

done

grader_signoff ${RUNS} ${SEED}

grader_msg <<EoT
The tests above are worth zero points because that's what the first assignment
draft had.  I won't add points to the project at this late date because it could
be perceived as unfair by student who had decided not to submit it for "beneficial
points" (although, this wouldn't be the case --- students would not necessarily 
know that).  I've kept the tests in the grader script because it can be darn 
helpful to know that you're code is off by one on the correlation factors 
or is somehow clobbering the random input streams.
                                                                   - KeH
EoT

