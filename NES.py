import sys
import itertools
import heapq as hq
from collections import deque
from enum import Enum, auto

# Define Event data type
class EventType(Enum):
    ARRIVAL = auto()
    PROCESS_START = auto()
    PROCESS_END = auto()
class Event:
    def __init__(self, type):
        self.type = type
        self.at = 0
        self.service = 0
        


def CorrNES(nfloor, nelev, tfile, ndays):
    nfloors = nfloor
    nelevs = nelev
    ndays = ndays
    counter = itertools.count()
    
    try:
        trace = open(tfile, 'r')
    except FileNotFoundError:
        # print(f"Error: The trace file at {tfile} was not found.")
        sys.exit(1)
    
    eventList = []
    t = 0
    
    
    # SSQ specific state
    peopleQueue = deque()

    # For Reporting
    i = 0
    
    # "Priming the pump"
    firstArrival = Event(EventType.GROUP_ARRIVAL)
    firstArrival.at = trunc_Exponential(10, 2, 90, trace)
    firstArrival.service = trunc_Geometric(0.65, 1, 8, trace)
    hq.heappush(eventList, (firstArrival.at, next(counter), firstArrival))
    
    while (len(eventList) > 0) :
        _, _, event = hq.heappop(eventList)
        t = event.at
        
        # PROCESS EVENT (ARRIVAL)
        if event.type == EventType.ARRIVAL:
            

        # PROCESS EVENT (PROCESS_START)
        elif event.type == EventType.PROCESS_START:
            
        
        # PROCESS EVENT (PROCESS_END)
        elif event.type == EventType.PROCESS_END:
            



    

return 


def Exponential(mu, u_trace):
    try:
        u_val = u_trace.readline()
        if not u_val: raise ValueError("EOF reached")
        u_val = float(u_val)
    except ValueError:
        # print(f"Error: Could not convert string to float or EOF reached.")
        sys.exit(1)
    return -mu * math.log(1 - u_val)