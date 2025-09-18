//+------------------------------------------------------------------------------------+  
//|            PhD-QmA.mq4                                                             |
//|      Copyright 2021, PhD Systems                                                   |
//|      https://www.phdForex.co.za                                                    |
//|      Based on QWMA correct                                                         |
//+------------------------------------------------------------------------------------+ 
#property copyright "https://www.phdForex.co.za"
#property link      "https://www.phdForex.co.za"

#property indicator_chart_window
#property indicator_buffers 6
#property indicator_color1  clrYellow
#property indicator_color2  clrGray
#property indicator_color3  clrMediumSeaGreen
#property indicator_color4  clrMediumSeaGreen
#property indicator_color5  clrCrimson
#property indicator_color6  clrCrimson

#property indicator_width1  1
#property indicator_width2  2
#property indicator_width3  2
#property indicator_width4  2
#property indicator_width5  2
#property indicator_width6  2
#property indicator_style1  STYLE_DOT

#property strict

enum enPrices {
   pr_close,      // Close
   pr_open,       // Open
   pr_high,       // High
   pr_low,        // Low
   pr_median,     // Median
   pr_typical,    // Typical
   pr_weighted,   // Weighted
   pr_average,    // Average (high+low+open+close)/4
   pr_medianb,    // Average median body (open+close)/2
   pr_tbiased,    // Trend biased price
   pr_haclose,    // Heiken ashi close
   pr_haopen ,    // Heiken ashi open
   pr_hahigh,     // Heiken ashi high
   pr_halow,      // Heiken ashi low
   pr_hamedian,   // Heiken ashi median
   pr_hatypical,  // Heiken ashi typical
   pr_haweighted, // Heiken ashi weighted
   pr_haaverage,  // Heiken ashi average
   pr_hamedianb,  // Heiken ashi median body
   pr_hatbiased   // Heiken ashi trend biased price
};

extern ENUM_TIMEFRAMES   TimeFrame      = PERIOD_CURRENT;  // Time frame
extern enPrices          Price        = pr_close;      // Ma price to use
extern int               QwmaPeriod     = 100;              // Period
extern double            Speed          = 20;               // Speed
extern int               corrLength     = 20;              // Correct length
extern bool              AverageVisible = true;            // average visible
bool               Interpolate    = true;            // Interpolate in multi time frame mode on/off?

double mas[],maUa[],maUb[],maDa[],maDb[],valc[],count[];
double corma[];
double prices[];
string indicatorFileName;
#define _mtfCall(_buff,_ind) iCustom(NULL,TimeFrame,indicatorFileName,PERIOD_CURRENT,QwmaPeriod,Speed,Price,corrLength,AverageVisible,_buff,_ind)

int OnInit() {
   IndicatorBuffers(9);
   SetIndexBuffer(0,mas,   INDICATOR_DATA); SetIndexStyle(0,DRAW_LINE);
   SetIndexBuffer(1,corma,INDICATOR_DATA); SetIndexStyle(1,DRAW_LINE);
   SetIndexBuffer(2,maUa, INDICATOR_DATA); SetIndexStyle(2,DRAW_LINE);
   SetIndexBuffer(3,maUb, INDICATOR_DATA); SetIndexStyle(3,DRAW_LINE);
   SetIndexBuffer(4,maDa, INDICATOR_DATA); SetIndexStyle(4,DRAW_LINE); 
   SetIndexBuffer(5,maDb, INDICATOR_DATA); SetIndexStyle(5,DRAW_LINE);
   
   SetIndexBuffer(6,valc);
   SetIndexBuffer(7,prices);
   SetIndexBuffer(8,count);
   
   indicatorFileName = WindowExpertName();
   TimeFrame         = fmax(TimeFrame,_Period); 
   
   //IndicatorSetString(INDICATOR_SHORTNAME, timeFrameToString(TimeFrame) + " (" + (string)QwmaPeriod + ")");   
   IndicatorShortName("PhD-QmA");
   return(INIT_SUCCEEDED);
}

void OnDeinit(const int reason){   }

int OnCalculate (const int       rates_total,
                 const int       prev_calculated,
                 const datetime& time[],
                 const double&   open[],
                 const double&   high[],
                 const double&   low[],
                 const double&   close[],
                 const long&     tick_volume[],
                 const long&     volume[],
                 const int&      spread[]) {
   
   int i, limit = fmin(rates_total-prev_calculated+1, rates_total-1); 
   count[0] = limit;
      
   if (TimeFrame != _Period) {
         
         limit = (int)fmax(limit, fmin(rates_total-1,_mtfCall(9,0)*TimeFrame/_Period));
         
         if (valc[limit]== 1) CleanPoint(limit,maUa,maUb);
         if (valc[limit]==-1) CleanPoint(limit,maDa,maDb);
         for (i=limit;i>=0 && !_StopFlag; i--) {
            int y = iBarShift(NULL,TimeFrame,time[i]);
               mas[i]   = _mtfCall(0,y);
               corma[i]   = _mtfCall(1,y);
             
               maUa[i] = maUb[i]  = EMPTY_VALUE;
               maDa[i] = maDb[i]  = EMPTY_VALUE;
               valc[i] = _mtfCall(6,y);
                     
               if (!Interpolate || (i>0 && y==iBarShift(NULL,TimeFrame,time[i-1]))) continue;
                  
               #define _interpolate(buff) buff[i+k] = buff[i]+(buff[i+n]-buff[i])*k/n
               int n,k; datetime dtime = iTime(NULL,TimeFrame,y);
                  for(n = 1; (i+n)<rates_total && time[i+n] >= dtime; n++) continue;	
                  for(k = 1; k<n && (i+n)<rates_total && (i+k)<rates_total; k++) {
                     _interpolate(mas); 
                      _interpolate(corma); 
                   
                  }                    
         } 
         for(i=limit;i>=0; i--)
         {      
            if (valc[i] ==  1)  PlotPoint(i,maUa,maUb,corma);
            if (valc[i] == -1)  PlotPoint(i,maDa,maDb,corma);     
         }
      return(rates_total);
   }
          
   if (valc[limit]== 1) CleanPoint(limit,maUa,maUb);
   if (valc[limit]==-1) CleanPoint(limit,maDa,maDb);
   for(i=limit;i>=0; i--) {  
           prices[i] = getPrice(Price,Open,Close,High,Low,i); if (i>Bars-QwmaPeriod) { corma[i] = prices[i]; continue; }
      
           double avg = iQwma( prices[i],   QwmaPeriod,Speed,i,0);
           double dev = iDeviation(prices,corrLength,avg,i);
           double v1  = MathPow(dev,2);
           double v2  = MathPow(corma[i+1]-avg,2);
           double k   = 0; if (v1<=v2 && v2!=0) k = 1.0-v1/v2;
                 corma[i] = corma[i+1]+k*(avg-corma[i+1]);
                 if (AverageVisible) mas[i] = avg;
                 
    //  ma[i]   = iQwma(iMA(NULL,0,1,0,MODE_SMA,MAPrice,i),   QwmaPeriod,Speed,i,0);  
      
      valc[i] = (i<rates_total-1) ? (avg>corma[i+1]) ? 1 : (avg<corma[i+1]) ? -1 :  valc[i+1]  : 0; 
      maUa[i] = maUb[i] = EMPTY_VALUE; if (valc[i] == 1) PlotPoint(i,maUa,maUb,corma);
      maDa[i] = maDb[i] = EMPTY_VALUE; if (valc[i] ==-1) PlotPoint(i,maDa,maDb,corma);
   }
   return(rates_total);
}

double workLwmp[][1];
double iQwma(double price, double period, double speed, int r, int instanceNo=0) {
   if (ArrayRange(workLwmp,0)!= Bars) ArrayResize(workLwmp,Bars); r=Bars-r-1;
   
   workLwmp[r][instanceNo] = price;
   double sumw = MathPow(period,speed);
   double sum  = sumw*price;

   for(int k=1; k<period && (r-k)>=0; k++) {
      
      double weight = MathPow(period-k,speed);
             sumw  += weight;
             sum   += weight*workLwmp[r-k][instanceNo];  
   }             
   
   return(sum/sumw);
}

void CleanPoint(int i,double& first[],double& second[]) {
   if (i>=Bars-3) return;
   if ((second[i]  != EMPTY_VALUE) && (second[i+1] != EMPTY_VALUE))
        second[i+1] = EMPTY_VALUE;
   else
      if ((first[i] != EMPTY_VALUE) && (first[i+1] != EMPTY_VALUE) && (first[i+2] == EMPTY_VALUE))
          first[i+1] = EMPTY_VALUE;
}

void PlotPoint(int i,double& first[],double& second[],double& from[]) {
   if (i>=Bars-2) return;
   if (first[i+1] == EMPTY_VALUE)
      if (first[i+2] == EMPTY_VALUE) 
            { first[i]  = from[i]; first[i+1]  = from[i+1]; second[i] = EMPTY_VALUE; }
      else  { second[i] = from[i]; second[i+1] = from[i+1]; first[i]  = EMPTY_VALUE; }
   else     { first[i]  = from[i];                          second[i] = EMPTY_VALUE; }
}

string sTfTable[] = {"M1","M5","M15","M30","H1","H4","D1","W1","MN"};
int    iTfTable[] = {1,5,15,30,60,240,1440,10080,43200};

string timeFrameToString(int tf) {
   for (int i=ArraySize(iTfTable)-1; i>=0; i--) 
         if (tf==iTfTable[i]) return(sTfTable[i]);
                              return("");
}

double workHa[][4];
double getPrice(int price, const double& open[], const double& close[], const double& high[], const double& low[], int i, int instanceNo=0) {
  if (price>=pr_haclose && price<=pr_hatbiased) {
      if (ArrayRange(workHa,0)!= Bars) ArrayResize(workHa,Bars);
         int r = Bars-i-1;
         
         double haOpen;
         if (r>0)
                haOpen  = (workHa[r-1][instanceNo+2] + workHa[r-1][instanceNo+3])/2.0;
         else   haOpen  = (open[i]+close[i])/2;
         double haClose = (open[i] + high[i] + low[i] + close[i]) / 4.0;
         double haHigh  = MathMax(high[i], MathMax(haOpen,haClose));
         double haLow   = MathMin(low[i] , MathMin(haOpen,haClose));

         if(haOpen  <haClose) { workHa[r][instanceNo+0] = haLow;  workHa[r][instanceNo+1] = haHigh; } 
         else                 { workHa[r][instanceNo+0] = haHigh; workHa[r][instanceNo+1] = haLow;  } 
                                workHa[r][instanceNo+2] = haOpen;
                                workHa[r][instanceNo+3] = haClose;
         switch (price) {
            case pr_haclose:     return(haClose);
            case pr_haopen:      return(haOpen);
            case pr_hahigh:      return(haHigh);
            case pr_halow:       return(haLow);
            case pr_hamedian:    return((haHigh+haLow)/2.0);
            case pr_hamedianb:   return((haOpen+haClose)/2.0);
            case pr_hatypical:   return((haHigh+haLow+haClose)/3.0);
            case pr_haweighted:  return((haHigh+haLow+haClose+haClose)/4.0);
            case pr_haaverage:   return((haHigh+haLow+haClose+haOpen)/4.0);
            case pr_hatbiased:
               if (haClose>haOpen)
                     return((haHigh+haClose)/2.0);
               else  return((haLow+haClose)/2.0);        
         }
   }
   
   switch (price) {
      case pr_close:     return(close[i]);
      case pr_open:      return(open[i]);
      case pr_high:      return(high[i]);
      case pr_low:       return(low[i]);
      case pr_median:    return((high[i]+low[i])/2.0);
      case pr_medianb:   return((open[i]+close[i])/2.0);
      case pr_typical:   return((high[i]+low[i]+close[i])/3.0);
      case pr_weighted:  return((high[i]+low[i]+close[i]+close[i])/4.0);
      case pr_average:   return((high[i]+low[i]+close[i]+open[i])/4.0);
      case pr_tbiased:   
               if (close[i]>open[i])
                     return((high[i]+close[i])/2.0);
               else  return((low[i]+close[i])/2.0);        
   }
   return(0);
}

double iDeviation(double& array[], double period, double ma, int i) {
   double sum = 0.00;
      for(int k=0; k<period; k++) sum += (array[i+k]-ma)*(array[i+k]-ma);
   return(MathSqrt(sum/period));
}
