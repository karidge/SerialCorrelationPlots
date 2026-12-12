import sys
import itertools
import heapq as hq
from collections import deque
from enum import Enum, auto
import math

# Define Event data type
class EventType(Enum):
    JOB_ARRIVAL = auto()
    JOB_COMPLETE = auto()
class Event:
    def __init__(self, type):
        self.type = type
        self.at = 0
        self.service = 0
        self.delay = 0
        

def Exponential(mu, u_trace):
    try:
        u_val = u_trace.readline()
        if not u_val: raise ValueError("EOF reached")
        u_val = float(u_val)
    except ValueError:
        # print(f"Error: Could not convert string to float or EOF reached.")
        sys.exit(1)
    return -mu * math.log(1 - u_val)


def CorrNES(a_trace, s_trace, W, n, J, lam, v):
    counter = itertools.count()
    
    try:
        u_a = open(a_trace, 'r')
    except FileNotFoundError:
        # print(f"Error: The trace file at {a_trace} was not found.")
        sys.exit(1)
    try:
        u_s = open(s_trace, 'r')
    except FileNotFoundError:
        # print(f"Error: The trace file at {s_trace} was not found.")
        sys.exit(1)
    
    eventList = []
    t = 0
    inService = False
    
    # SSQ specific state
    jobQueue = deque()

    # For Reporting
    i = 0
    d_bar = 0
    s_bar = 0
    s_squared = 0
    d_vals = []
    
    # "Priming the pump"
    firstArrival = Event(EventType.JOB_ARRIVAL)
    firstArrival.at = Exponential(1.0/lam, u_a)
    firstArrival.service = Exponential(v, u_s)
    hq.heappush(eventList, (firstArrival.at, next(counter), firstArrival))
    
    while (len(eventList) > 0) :
        _, _, event = hq.heappop(eventList)
        t = event.at
        
        # PROCESS EVENT (JOB_ARRIVAL)
        if event.type == EventType.JOB_ARRIVAL:
            jobQueue.append(event)

            if i + len(jobQueue) < n:
                nextArrival = Event(EventType.JOB_ARRIVAL)
                nextArrival.at = t + Exponential(1/lam, u_a)
                nextArrival.service = Exponential(v, u_s)
                hq.heappush(eventList, (nextArrival.at, next(counter), nextArrival))
            else:
                a_n = t
            
        
        # PROCESS EVENT (JOB_COMPLETE)
        elif event.type == EventType.JOB_COMPLETE:
            inService = False
            
            # if t > W:
            #     i += 1
            #     d = event.delay - d_bar
            #     s_squared += ((i-1)/i) * (d**2)
            #     d_bar += (d/i)
            #     s_bar += (1/i) * (event.service - s_bar)
            #     d_vals.append(event.delay)

        if not inService and jobQueue:
            event = jobQueue.popleft()
            event.delay = t - event.at
            event.at = t + event.service
            event.type = EventType.JOB_COMPLETE
            hq.heappush(eventList, (event.at, next(counter), event))
            inService = True
            
            if t > W:
                i += 1
                d = event.delay - d_bar
                s_squared += ((i-1)/i) * (d**2)
                d_bar += (d/i)
                s_bar += (1/i) * (event.service - s_bar)
                d_vals.append(event.delay)

    # print(f"i = {i}, n = {n}")
    # print(f"{d_vals[3600:]}")
    s_squared /= i
    ti = (s_bar*n) / (a_n-W)
    c_j = []
    for j in range(1, J+1):
        cSum = 0
        for k in range(n-j):
            cSum += d_vals[k]*d_vals[k+j]
        c_j.append(((cSum/(n-j)) - d_bar**2)/s_squared)
        
    return c_j, ti